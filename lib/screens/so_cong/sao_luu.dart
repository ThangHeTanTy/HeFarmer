import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/price_service.dart';
import '../../services/so_cong.dart';
import '../../services/so_cong_store.dart';
import '../../theme.dart';
import 'widgets.dart';

/// SAO LƯU SỔ CÔNG: mất máy là mất sổ (app đặt allowBackup=false), nên bác
/// gửi file sổ cho chính mình qua Zalo "Cloud của tôi" hoặc Google Drive.
/// Đổi máy thì "Khôi phục từ file".

const _lanCuoiKey = 'so_cong_sao_luu_cuoi_v1';

/// Sau chừng này ngày chưa sao lưu thì nhắc
const ngayNhacSaoLuu = 7;

class TinhTrangSaoLuu {
  final String? lanCuoi; // yyyy-MM-dd, null = chưa lần nào
  final int? soNgay; // số ngày từ lần cuối
  final bool canNhac;
  const TinhTrangSaoLuu(this.lanCuoi, this.soNgay, this.canNhac);
}

/// Thuần (test được): có cần nhắc sao lưu không
TinhTrangSaoLuu tinhTrangSaoLuu(
    {required bool coDuLieu,
    required String? lanCuoi,
    required String homNay}) {
  if (lanCuoi == null) return TinhTrangSaoLuu(null, null, coDuLieu);
  final n = DateTime.parse(homNay).difference(DateTime.parse(lanCuoi)).inDays;
  return TinhTrangSaoLuu(lanCuoi, n, coDuLieu && n >= ngayNhacSaoLuu);
}

Future<TinhTrangSaoLuu> docTinhTrangSaoLuu(SoCongStore store) async {
  final prefs = await SharedPreferences.getInstance();
  return tinhTrangSaoLuu(
    coDuLieu: await store.coDuLieu(),
    lanCuoi: prefs.getString(_lanCuoiKey),
    homNay: todayKey(),
  );
}

/// Lời nhắc ngắn: "7 ngày chưa sao lưu sổ" / "Chưa sao lưu sổ lần nào"
String loiNhacSaoLuu(TinhTrangSaoLuu t) => t.lanCuoi == null
    ? 'Chưa sao lưu sổ lần nào'
    : '${t.soNgay} ngày chưa sao lưu sổ';

/// Gửi file sao lưu. Trả về true nếu bác đã chọn nơi gửi.
Future<bool> guiSaoLuu(BuildContext context, SoCongStore store) async {
  try {
    final json = await store.xuatSaoLuu();
    final homNay = todayKey();
    final kq = await SharePlus.instance.share(ShareParams(
      files: [
        XFile.fromData(utf8.encode(json), mimeType: 'application/json'),
      ],
      fileNameOverrides: ['HeFarmer-so-cong-$homNay.json'],
      subject: 'Sao lưu sổ công HeFarmer ${ngayDayDu(homNay)}',
      text: 'File sao lưu sổ công HeFarmer ngày ${ngayDayDu(homNay)}. '
          'Đổi máy thì mở HeFarmer → Tôi → Khôi phục từ file.',
    ));
    if (kq.status == ShareResultStatus.dismissed) return false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lanCuoiKey, homNay);
    return true;
  } catch (_) {
    if (context.mounted) {
      baoNhanh(context, 'Chưa gửi được file sao lưu. Bác thử lại nhé.',
          loi: true);
    }
    return false;
  }
}

/// Chọn file sao lưu, hỏi lại, rồi thay sổ trong máy. Trả về true nếu đã
/// khôi phục.
Future<bool> khoiPhucTuFile(BuildContext context, SoCongStore store) async {
  TomTatSaoLuu tt;
  try {
    final f = await FilePicker.pickFile();
    if (f == null) return false; // bác bấm quay lại
    final text = utf8.decode(await f.readAsBytes(), allowMalformed: true);
    tt = SoCongStore.docSaoLuu(text);
  } on FormatException catch (e) {
    if (context.mounted) baoNhanh(context, e.message, loi: true);
    return false;
  } catch (_) {
    if (context.mounted) {
      baoNhanh(context, 'Không mở được file. Bác thử chọn lại.', loi: true);
    }
    return false;
  }
  if (!context.mounted) return false;
  final ngay = tt.taoLuc == null
      ? ''
      : ' (sao lưu ngày ${tt.taoLuc!.day}/${tt.taoLuc!.month}/${tt.taoLuc!.year})';
  final coSo = await store.coDuLieu();
  if (!context.mounted) return false;
  final ok = await hoiLai(
    context,
    tieuDe: 'Khôi phục sổ công?',
    noiDung: 'File$ngay có ${tt.soVu} vụ, ${tt.soNguoi} người làm.'
        '${coSo ? '\n\nSổ đang có trong máy sẽ được THAY bằng sổ trong file.' : ''}',
    dongY: 'Khôi phục',
    nguyHiem: coSo,
  );
  if (!ok) return false;
  try {
    await store.khoiPhuc(tt);
  } catch (_) {
    if (context.mounted) {
      baoNhanh(context, 'Khôi phục chưa được. Sổ trong máy vẫn giữ nguyên.',
          loi: true);
    }
    return false;
  }
  if (context.mounted) baoNhanh(context, 'Đã khôi phục sổ công.');
  return true;
}

/// Thẻ "Sao lưu sổ công" trong mục Tôi
class TheSaoLuu extends StatefulWidget {
  final SoCongStore? store;
  const TheSaoLuu({super.key, this.store});

  @override
  State<TheSaoLuu> createState() => _TheSaoLuuState();
}

class _TheSaoLuuState extends State<TheSaoLuu> {
  SoCongStore get _store => widget.store ?? SoCongStore.instance;
  TinhTrangSaoLuu? _tt;

  @override
  void initState() {
    super.initState();
    _doc();
  }

  Future<void> _doc() async {
    try {
      final t = await docTinhTrangSaoLuu(_store);
      if (mounted) setState(() => _tt = t);
    } catch (_) {/* chưa đọc được: để trống */}
  }

  @override
  Widget build(BuildContext context) {
    final t = _tt;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Sao lưu sổ công',
            style:
                TextStyle(fontSize: AppFont.big, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        if (t != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: t.canNhac ? AppColors.sellBg : AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              t.lanCuoi == null
                  ? 'Chưa sao lưu lần nào'
                  : 'Lần cuối: ${ngayThang(t.lanCuoi!)}'
                      '${t.soNgay == 0 ? ' — hôm nay' : ' — ${t.soNgay} ngày trước'}',
              style: TextStyle(
                  fontSize: AppFont.small,
                  fontWeight: FontWeight.w700,
                  color:
                      t.canNhac ? const Color(0xFF6B3700) : AppColors.primary),
            ),
          ),
        const SizedBox(height: 8),
        const Text(
          'Mất máy là mất sổ. Bấm nút dưới, chọn Zalo → Cloud của tôi '
          '(hoặc Google Drive) để gửi file sổ cho chính mình.',
          style: TextStyle(fontSize: AppFont.small, height: 1.4),
        ),
        const SizedBox(height: 10),
        NutChinh('Gửi file sao lưu', icon: Icons.upload, onPressed: () async {
          await guiSaoLuu(context, _store);
          _doc();
        }),
        const SizedBox(height: 8),
        NutVien('Khôi phục từ file', icon: Icons.restore, onPressed: () async {
          await khoiPhucTuFile(context, _store);
          _doc();
        }),
        const SizedBox(height: 6),
        const Text(
          'Đổi máy: cài HeFarmer, bật Sổ công, bấm "Khôi phục từ file" rồi chọn '
          'file đã gửi.',
          style: TextStyle(
              fontSize: AppFont.small - 1, color: AppColors.textMuted),
        ),
      ]),
    );
  }
}
