import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart' show getDatabasesPath;

import 'account_service.dart';
import 'cham_soc.dart';
import 'price_server.dart';
import 'settings_service.dart';
import 'weather_service.dart';

/// KHO MỤC CHĂM SÓC: nội dung cẩm nang + vườn/đàn bác đã khai + số điện
/// thoại thú y, khuyến nông.
///
/// Cẩm nang có sẵn trong app nên mở là đọc được, không cần mạng. Máy chủ
/// (nhánh `data`, cùng chỗ với giá) có bản mới hơn thì tải về dùng cho lần
/// sau — sửa nội dung không cần phát hành app mới.

const camNangAsset = 'assets/cham_soc/cam_nang.json';
const _vuonKey = 'cham_soc_vuon_v1';
const _soDienThoaiKey = 'cham_soc_sdt_v1';
const _hoiMayChuKey = 'cham_soc_hoi_may_chu_v1';
const _daNhacKey = 'cham_soc_da_nhac_v1';

// ---------- Cẩm nang ----------

CamNang? _camNang;

/// Đọc cẩm nang (chỉ đọc file một lần, sau đó giữ trong bộ nhớ)
Future<CamNang> docCamNang() async {
  final co = _camNang;
  if (co != null) return co;
  // rootBundle.load thay vì loadString: loadString mở luồng riêng khi file
  // lớn hơn 50 KB, chậm hơn hẳn đọc thẳng
  final d = await rootBundle.load(camNangAsset);
  final trongApp = CamNang.tryParse(utf8.decode(d.buffer.asUint8List(
      d.offsetInBytes, d.lengthInBytes)))!;
  final taiVe = await _docBanTaiVe();
  // App mới cài có thể mang bản mới hơn bản tải về từ trước
  return _camNang = taiVe != null && taiVe.version > trongApp.version
      ? taiVe
      : trongApp;
}

Future<File?> _fileTaiVe() async {
  try {
    return File(p.join(await getDatabasesPath(), 'cam_nang.json'));
  } catch (_) {
    return null; // không có chỗ lưu (hoặc đang chạy test)
  }
}

Future<CamNang?> _docBanTaiVe() async {
  try {
    final f = await _fileTaiVe();
    if (f == null || !await f.exists()) return null;
    return CamNang.tryParse(await f.readAsString());
  } catch (_) {
    return null;
  }
}

/// Hỏi máy chủ có cẩm nang mới không, tối đa 1 lần/ngày. Trả về bản mới nếu
/// có. Lỗi mạng, file hỏng -> null, app dùng tiếp bản đang có.
Future<CamNang?> capNhatCamNang({
  Future<String?> Function(String path) tai = fetchFromPriceServer,
  DateTime? now,
}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final homNay = (now ?? DateTime.now()).toIso8601String().substring(0, 10);
    if (prefs.getString(_hoiMayChuKey) == homNay) return null;
    final text = await tai('cam_nang.json');
    if (text == null) return null;
    await prefs.setString(_hoiMayChuKey, homNay);
    final moi = CamNang.tryParse(text);
    final dangDung = await docCamNang();
    if (moi == null || moi.version <= dangDung.version) return null;
    final f = await _fileTaiVe();
    if (f != null) {
      // ghi ra file tạm rồi đổi tên: tắt máy giữa chừng cũng không hỏng file
      final tam = File('${f.path}.tam');
      await tam.writeAsString(text, flush: true);
      await tam.rename(f.path);
    }
    return _camNang = moi;
  } catch (_) {
    return null;
  }
}

@visibleForTesting
void quenCamNang() => _camNang = null;

// ---------- Vườn / đàn ----------

Future<List<Vuon>> docVuon() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_vuonKey);
    if (raw == null) return [];
    return [
      for (final e in jsonDecode(raw) as List)
        Vuon.fromJson(e as Map<String, dynamic>),
    ];
  } catch (_) {
    return [];
  }
}

Future<void> luuVuon(List<Vuon> ds) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
      _vuonKey, jsonEncode([for (final v in ds) v.toJson()]));
}

// ---------- Số điện thoại thú y / khuyến nông ----------

/// Cây thì gọi khuyến nông, con thì gọi thú y
String nguoiGiup(Loai l) => l.laCay ? 'khuyến nông' : 'thú y';

String _khoaSo(Loai l) => l.laCay ? 'khuyennong' : 'thuy';

Future<Map<String, dynamic>> _docSo(SharedPreferences prefs) async {
  try {
    return jsonDecode(prefs.getString(_soDienThoaiKey) ?? '{}')
        as Map<String, dynamic>;
  } catch (_) {
    return {};
  }
}

Future<String> docSoDienThoai(Loai l) async =>
    (await _docSo(await SharedPreferences.getInstance()))[_khoaSo(l)]
        as String? ??
    '';

Future<void> luuSoDienThoai(Loai l, String so) async {
  final prefs = await SharedPreferences.getInstance();
  final m = await _docSo(prefs);
  m[_khoaSo(l)] = so.replaceAll(RegExp(r'[^0-9+]'), '');
  await prefs.setString(_soDienThoaiKey, jsonEncode(m));
}

const _kenhGoi = MethodChannel('hefarmer/goi');

/// Mở bàn phím gọi với số điền sẵn (bác tự bấm gọi, app không tự gọi).
/// Trả về false nếu máy không gọi điện được.
Future<bool> moBanPhimGoi(String so) async {
  try {
    await _kenhGoi.invokeMethod<void>('quay', {'so': so});
    return true;
  } catch (_) {
    return false;
  }
}

// ---------- Thời tiết để ghép vào việc ----------

WeatherData? _thoiTiet;
DateTime? _thoiTietLuc;
String? _thoiTietO;

/// Dự báo tại "Vị trí của tôi". Chưa đặt vị trí -> null (không hỏi GPS ở
/// đây, để mở mục Chăm sóc không bật ra hộp xin quyền). Giữ 1 giờ.
Future<WeatherData?> thoiTietChoViec() async {
  try {
    final nha = await getHomeLocation();
    if (nha == null) return null;
    final o = '${nha.latitude},${nha.longitude}';
    final luc = _thoiTietLuc;
    if (_thoiTiet != null &&
        _thoiTietO == o &&
        luc != null &&
        DateTime.now().difference(luc) < const Duration(hours: 1)) {
      return _thoiTiet;
    }
    final w = await fetchWeather(nha.latitude, nha.longitude);
    _thoiTiet = w;
    _thoiTietLuc = DateTime.now();
    _thoiTietO = o;
    return w;
  } catch (_) {
    return null;
  }
}

// ---------- Nhắc mỗi tuần một lần ----------

/// Thứ Hai của tuần chứa [d]
String _tuanCua(DateTime d) =>
    congNgay(d, 1 - d.weekday).toIso8601String().substring(0, 10);

/// Câu nhắc của tuần này, hoặc null nếu không cần nhắc: chưa bật mục Chăm
/// sóc, tuần này nhắc rồi, đang ban đêm, hoặc không có việc gì.
Future<({String tieuDe, String noiDung})?> cauNhacTuan({DateTime? now}) async {
  final t = now ?? DateTime.now();
  if (t.hour < 6 || t.hour >= 20) return null;
  final prefs = await SharedPreferences.getInstance();
  if (!(prefs.getBool(chamSocKey) ?? false)) return null;
  if (prefs.getString(_daNhacKey) == _tuanCua(t)) return null;
  final ds = await docVuon();
  if (ds.isEmpty) return null;

  final cn = await docCamNang();
  final viec = <String>[];
  for (final v in ds) {
    final l = cn.tim(v.loai);
    if (l == null) continue;
    for (final x in tinhViec(l, v, t)) {
      if (x.trangThai != TrangThai.canLam) continue;
      final ten = '${l.icon} ${x.viec.ten}';
      if (!viec.contains(ten)) viec.add(ten);
    }
  }
  if (viec.isEmpty) return null;
  final con = viec.length - 3;
  return (
    tieuDe: 'Tuần này có ${viec.length} việc chăm sóc',
    noiDung: viec.take(3).join(', ') + (con > 0 ? ' và $con việc nữa' : ''),
  );
}

/// Ghi lại là tuần này đã nhắc (hoặc bác đã tự mở mục Chăm sóc xem rồi)
Future<void> ghiDaNhacTuan({DateTime? now}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_daNhacKey, _tuanCua(now ?? DateTime.now()));
}

/// Có cần Android đánh thức app để nhắc việc không
Future<bool> canNhacChamSoc() async {
  final prefs = await SharedPreferences.getInstance();
  return (prefs.getBool(chamSocKey) ?? false) && (await docVuon()).isNotEmpty;
}
