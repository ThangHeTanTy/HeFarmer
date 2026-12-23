/// CHĂM SÓC CÂY TRỒNG, VẬT NUÔI — chỉ có phần tính toán, không đụng tới
/// giao diện, mạng hay bộ nhớ máy (để kiểm thử được).
///
/// Nội dung (việc cần làm, dấu hiệu bệnh...) nằm trong file
/// `assets/cham_soc/cam_nang.json`, KHÔNG viết cứng trong mã: người chuyên
/// môn duyệt và sửa được mà không cần biết lập trình.
library;

import 'dart:convert';

import 'weather_service.dart';

/// Phiên bản định dạng file cẩm nang. Đổi cấu trúc không tương thích thì
/// tăng số này; app gặp phiên bản lạ sẽ bỏ qua, dùng bản có sẵn trong máy.
const camNangSchema = 1;

// ================== NỘI DUNG CẨM NANG ==================

/// Nguồn tài liệu của một mục
class Nguon {
  final String id;
  final String ten;
  final String url;
  const Nguon(this.id, this.ten, this.url);
}

/// Giai đoạn của cây (theo tuổi) hoặc của con (theo cỡ, bác tự chọn)
class GiaiDoan {
  final String id;
  final String ten;
  final String moTa;

  /// Cây: năm tuổi bắt đầu giai đoạn này (năm trồng = 1). Con: null.
  final int? tuNam;
  const GiaiDoan(this.id, this.ten, this.moTa, this.tuNam);
}

/// Một việc cần làm
class Viec {
  final String id;
  final String ten;
  final String icon;
  final String tom; // một câu ngắn hiện ngay ở danh sách
  final List<String> giaiDoan; // rỗng = giai đoạn nào cũng làm
  final (int, int)? thang; // từ tháng .. đến tháng (11..1 là vắt qua năm)
  final (int, int)? ngay; // từ ngày .. đến ngày, kể từ ngày nhập đàn
  final int? lap; // làm lại sau bao nhiêu ngày
  final String? sau; // chỉ nhắc sau khi đã làm xong việc này...
  final int cho; // ...và chờ thêm chừng này ngày
  final bool hangNgay; // việc mỗi ngày: chỉ liệt kê, không bắt bấm "xong"
  final String? loai; // bonphan | tuoi | phoi: để ghép với thời tiết
  final List<String> cach;
  final String? luuY;
  final List<String> dauHieu; // dấu hiệu bệnh nên xem cùng
  final List<String> nguon;

  const Viec({
    required this.id,
    required this.ten,
    required this.icon,
    required this.tom,
    this.giaiDoan = const [],
    this.thang,
    this.ngay,
    this.lap,
    this.sau,
    this.cho = 0,
    this.hangNgay = false,
    this.loai,
    this.cach = const [],
    this.luuY,
    this.dauHieu = const [],
    this.nguon = const [],
  });
}

/// Một phần trong trang cẩm nang
class MucCamNang {
  final String tieuDe;
  final List<String> y;
  const MucCamNang(this.tieuDe, this.y);
}

class TrangCamNang {
  final String id;
  final String ten;
  final String icon;
  final List<MucCamNang> muc;
  final List<String> nguon;
  const TrangCamNang(this.id, this.ten, this.icon, this.muc, this.nguon);
}

/// Mức độ của một dấu hiệu bệnh
enum MucDo {
  khan, // báo thú y / cán bộ NGAY
  som, // gọi trong ngày
  thuong, // tự xem kỹ thêm, xử lý được
}

class KhaNang {
  final String ten;
  final String nhinKy; // nhìn thêm chỗ nào để biết đúng là nó
  final List<String> lam;
  const KhaNang(this.ten, this.nhinKy, this.lam);
}

class DauHieu {
  final String id;
  final String ten; // tả bằng thứ bác NHÌN THẤY, không phải tên bệnh
  final String nhom; // "Trên lá", "Trên cành"...
  final String hinh; // tên hình vẽ minh hoạ
  final MucDo mucDo;
  final List<String> lamNgay;
  final List<KhaNang> khaNang;
  final List<String> nguon;
  const DauHieu({
    required this.id,
    required this.ten,
    required this.nhom,
    required this.hinh,
    required this.mucDo,
    required this.lamNgay,
    required this.khaNang,
    required this.nguon,
  });
}

/// Một loại cây trồng / vật nuôi
class Loai {
  final String id;
  final String ten;
  final String icon;
  final bool laCay; // true: cây (tính theo năm trồng); false: con (ngày nhập)
  final String phamVi; // nội dung áp dụng cho giống nào, vùng nào
  final List<GiaiDoan> giaiDoan;
  final List<Viec> viec;
  final List<TrangCamNang> trang;
  final List<DauHieu> dauHieu;

  const Loai({
    required this.id,
    required this.ten,
    required this.icon,
    required this.laCay,
    required this.phamVi,
    required this.giaiDoan,
    required this.viec,
    required this.trang,
    required this.dauHieu,
  });

  GiaiDoan? timGiaiDoan(String? id) {
    for (final g in giaiDoan) {
      if (g.id == id) return g;
    }
    return null;
  }

  DauHieu? timDauHieu(String id) {
    for (final d in dauHieu) {
      if (d.id == id) return d;
    }
    return null;
  }
}

class CamNang {
  final int version;

  /// "Nguyễn Văn A, Trạm Khuyến nông B, 12/1/2027" — rỗng là CHƯA duyệt
  final String duyet;
  final List<Loai> loai;
  final Map<String, Nguon> nguon;
  const CamNang({
    required this.version,
    required this.duyet,
    required this.loai,
    required this.nguon,
  });

  bool get daDuyet => duyet.isNotEmpty;

  Loai? tim(String id) {
    for (final l in loai) {
      if (l.id == id) return l;
    }
    return null;
  }

  List<Nguon> nguonCua(List<String> ids) =>
      [for (final id in ids) if (nguon[id] != null) nguon[id]!];

  /// Đọc file cẩm nang. Sai định dạng hoặc khác phiên bản -> null, để app
  /// dùng tiếp bản cũ thay vì hiện nội dung hỏng.
  static CamNang? tryParse(String text) {
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      if (j['schema'] != camNangSchema) return null;
      return CamNang(
        version: (j['version'] as num).toInt(),
        duyet: j['duyet'] as String? ?? '',
        nguon: {
          for (final e in (j['nguon'] as Map<String, dynamic>).entries)
            e.key: Nguon(e.key, (e.value as Map)['ten'] as String,
                (e.value as Map)['url'] as String? ?? ''),
        },
        loai: [for (final l in j['loai'] as List) _loai(l as Map<String, dynamic>)],
      );
    } catch (_) {
      return null;
    }
  }
}

List<String> _chuoi(Object? v) => [for (final e in (v as List? ?? [])) e as String];

(int, int)? _khoang(Object? v) {
  if (v == null) return null;
  final l = v as List;
  return ((l[0] as num).toInt(), (l[1] as num).toInt());
}

Loai _loai(Map<String, dynamic> j) => Loai(
      id: j['id'] as String,
      ten: j['ten'] as String,
      icon: j['icon'] as String,
      laCay: j['nhom'] == 'cay',
      phamVi: j['phamVi'] as String,
      giaiDoan: [
        for (final g in j['giaiDoan'] as List)
          GiaiDoan(g['id'] as String, g['ten'] as String, g['moTa'] as String,
              (g['tuNam'] as num?)?.toInt()),
      ],
      viec: [
        for (final v in j['viec'] as List)
          Viec(
            id: v['id'] as String,
            ten: v['ten'] as String,
            icon: v['icon'] as String,
            tom: v['tom'] as String,
            giaiDoan: _chuoi(v['giaiDoan']),
            thang: _khoang(v['thang']),
            ngay: _khoang(v['ngay']),
            lap: (v['lap'] as num?)?.toInt(),
            sau: v['sau'] as String?,
            cho: (v['cho'] as num?)?.toInt() ?? 0,
            hangNgay: v['hangNgay'] == true,
            loai: v['loai'] as String?,
            cach: _chuoi(v['cach']),
            luuY: v['luuY'] as String?,
            dauHieu: _chuoi(v['dauHieu']),
            nguon: _chuoi(v['nguon']),
          ),
      ],
      trang: [
        for (final t in j['trang'] as List)
          TrangCamNang(
            t['id'] as String,
            t['ten'] as String,
            t['icon'] as String,
            [
              for (final m in t['muc'] as List)
                MucCamNang(m['tieuDe'] as String, _chuoi(m['y'])),
            ],
            _chuoi(t['nguon']),
          ),
      ],
      dauHieu: [
        for (final d in j['dauHieu'] as List)
          DauHieu(
            id: d['id'] as String,
            ten: d['ten'] as String,
            nhom: d['nhom'] as String,
            hinh: d['hinh'] as String,
            mucDo: MucDo.values.byName(d['mucDo'] as String),
            lamNgay: _chuoi(d['lamNgay']),
            khaNang: [
              for (final k in d['khaNang'] as List)
                KhaNang(k['ten'] as String, k['nhinKy'] as String,
                    _chuoi(k['lam'])),
            ],
            nguon: _chuoi(d['nguon']),
          ),
      ],
    );

// ================== VƯỜN / ĐÀN CỦA BÁC ==================

DateTime chiNgay(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime congNgay(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Số ngày từ [a] đến [b] (b sau a thì dương)
int soNgay(DateTime a, DateTime b) => DateTime.utc(b.year, b.month, b.day)
    .difference(DateTime.utc(a.year, a.month, a.day))
    .inDays;

String _luuNgay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}'
    '-${d.day.toString().padLeft(2, '0')}';

/// Giữ lại chừng này lần làm gần nhất của mỗi việc
const _nhoToiDa = 12;

/// Heo lớn dần: sau chừng này ngày thì hỏi lại xem đã sang cỡ khác chưa
const hoiLaiCoSau = 30;

/// Một vườn cây hoặc một đàn vật nuôi bác đã khai
class Vuon {
  final String id;
  final String loai; // id của Loai
  final String ten; // "Rẫy sau nhà" — để trống cũng được
  final int? namTrong; // cây: năm trồng
  final DateTime? ngayNhap; // con: ngày đem về
  final String? giaiDoan; // con: cỡ bác chọn
  final DateTime? giaiDoanTu; // con: chọn cỡ đó từ ngày nào
  final Map<String, List<DateTime>> xong; // id việc -> các lần đã làm (cũ->mới)

  const Vuon({
    required this.id,
    required this.loai,
    this.ten = '',
    this.namTrong,
    this.ngayNhap,
    this.giaiDoan,
    this.giaiDoanTu,
    this.xong = const {},
  });

  Vuon copyWith({
    String? ten,
    int? namTrong,
    DateTime? ngayNhap,
    String? giaiDoan,
    DateTime? giaiDoanTu,
    Map<String, List<DateTime>>? xong,
  }) =>
      Vuon(
        id: id,
        loai: loai,
        ten: ten ?? this.ten,
        namTrong: namTrong ?? this.namTrong,
        ngayNhap: ngayNhap ?? this.ngayNhap,
        giaiDoan: giaiDoan ?? this.giaiDoan,
        giaiDoanTu: giaiDoanTu ?? this.giaiDoanTu,
        xong: xong ?? this.xong,
      );

  DateTime? lanCuoi(String viec) {
    final l = xong[viec];
    return l == null || l.isEmpty ? null : l.last;
  }

  Vuon danhDauXong(String viec, DateTime ngay) {
    final cu = xong[viec] ?? const <DateTime>[];
    final d = chiNgay(ngay);
    if (cu.isNotEmpty && cu.last == d) return this; // bấm hai lần
    final moi = [...cu, d];
    return copyWith(xong: {
      ...xong,
      viec: moi.length > _nhoToiDa ? moi.sublist(moi.length - _nhoToiDa) : moi,
    });
  }

  /// Bấm nhầm "xong": bỏ lần gần nhất, các lần trước vẫn còn
  Vuon boDanhDau(String viec) {
    final cu = xong[viec] ?? const <DateTime>[];
    if (cu.isEmpty) return this;
    final moi = {...xong};
    if (cu.length == 1) {
      moi.remove(viec);
    } else {
      moi[viec] = cu.sublist(0, cu.length - 1);
    }
    return copyWith(xong: moi);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'loai': loai,
        'ten': ten,
        if (namTrong != null) 'namTrong': namTrong,
        if (ngayNhap != null) 'ngayNhap': _luuNgay(ngayNhap!),
        if (giaiDoan != null) 'giaiDoan': giaiDoan,
        if (giaiDoanTu != null) 'giaiDoanTu': _luuNgay(giaiDoanTu!),
        'xong': {
          for (final e in xong.entries) e.key: e.value.map(_luuNgay).toList(),
        },
      };

  factory Vuon.fromJson(Map<String, dynamic> j) => Vuon(
        id: j['id'] as String,
        loai: j['loai'] as String,
        ten: j['ten'] as String? ?? '',
        namTrong: (j['namTrong'] as num?)?.toInt(),
        ngayNhap: _docNgay(j['ngayNhap']),
        giaiDoan: j['giaiDoan'] as String?,
        giaiDoanTu: _docNgay(j['giaiDoanTu']),
        xong: {
          for (final e in ((j['xong'] as Map?) ?? {}).entries)
            e.key as String: [
              for (final d in e.value as List) DateTime.parse(d as String),
            ],
        },
      );
}

DateTime? _docNgay(Object? v) => v == null ? null : DateTime.parse(v as String);

/// Vườn đang ở giai đoạn nào. Cây: tính theo năm trồng, sang năm tự lên
/// tuổi. Con: theo cỡ bác chọn (app không tự đoán cân nặng).
GiaiDoan? giaiDoanCua(Loai l, Vuon v, DateTime homNay) {
  if (!l.laCay) return l.timGiaiDoan(v.giaiDoan) ?? l.giaiDoan.firstOrNull;
  final nam = v.namTrong;
  if (nam == null) return l.giaiDoan.lastOrNull;
  final tuoi = homNay.year - nam + 1;
  GiaiDoan? kq = l.giaiDoan.firstOrNull;
  for (final g in l.giaiDoan) {
    if ((g.tuNam ?? 1) <= tuoi) kq = g;
  }
  return kq;
}

/// Đã đến lúc hỏi lại cỡ vật nuôi chưa (đang ở cỡ cuối thì thôi)
bool nenHoiLaiCo(Loai l, Vuon v, DateTime homNay) {
  if (l.laCay || v.giaiDoanTu == null) return false;
  if (v.giaiDoan == l.giaiDoan.lastOrNull?.id) return false;
  return soNgay(v.giaiDoanTu!, homNay) >= hoiLaiCoSau;
}

// ================== VIỆC TUẦN NÀY ==================

enum TrangThai { canLam, sapToi, daXong }

class ViecCuaVuon {
  final Viec viec;
  final TrangThai trangThai;

  /// Cần làm: hạn cuối của đợt (nếu có). Sắp tới: ngày bắt đầu.
  /// Đã xong: ngày làm lần tới (nếu là việc lặp lại).
  final DateTime? ngay;
  const ViecCuaVuon(this.viec, this.trangThai, [this.ngay]);
}

/// Việc sắp tới chỉ báo trước chừng này ngày, để danh sách khỏi dài
const _baoTruoc = 30;

/// Khoảng thời gian làm một việc: đợt đang diễn ra, hoặc đợt gần nhất sắp
/// tới. null = đã qua hẳn (việc theo ngày nhập đàn).
({DateTime tu, DateTime den})? dotCua(Viec v, Vuon vuon, DateTime homNay) {
  final t = v.thang;
  if (t != null) {
    for (var nam = homNay.year - 1; ; nam++) {
      final den = DateTime(t.$2 < t.$1 ? nam + 1 : nam, t.$2 + 1, 0);
      if (!den.isBefore(chiNgay(homNay))) {
        return (tu: DateTime(nam, t.$1, 1), den: den);
      }
    }
  }
  final n = v.ngay;
  if (n != null) {
    final nhap = vuon.ngayNhap;
    if (nhap == null) return null;
    final den = congNgay(nhap, n.$2);
    if (den.isBefore(chiNgay(homNay))) return null;
    return (tu: congNgay(nhap, n.$1), den: den);
  }
  return (tu: DateTime(1970), den: DateTime(9999));
}

/// Danh sách việc của một vườn/đàn tính đến hôm nay, theo đúng thứ tự
/// quan trọng ghi trong file cẩm nang.
List<ViecCuaVuon> tinhViec(Loai l, Vuon vuon, DateTime now) {
  final homNay = chiNgay(now);
  final gd = giaiDoanCua(l, vuon, homNay)?.id;
  final kq = <ViecCuaVuon>[];
  bool hopTuoi(Viec v) => v.giaiDoan.isEmpty || v.giaiDoan.contains(gd);
  for (final v in l.viec) {
    if (v.hangNgay || !hopTuoi(v)) continue;
    final dot = dotCua(v, vuon, homNay);
    if (dot == null) continue;
    final coHan = v.thang != null || v.ngay != null;

    // Lần làm gần nhất, chỉ tính trong đợt này
    DateTime? trongDot(String id) {
      final d = vuon.lanCuoi(id);
      return d == null || d.isBefore(dot.tu) ? null : d;
    }

    final lan = trongDot(v.id);
    void them(TrangThai t, [DateTime? ngay]) => kq.add(ViecCuaVuon(v, t, ngay));

    // Việc phải làm trước nó (cây tuổi này không có việc đó thì bỏ qua)
    final canTruoc = l.viec.any((x) => x.id == v.sau && hopTuoi(x));
    final truoc = canTruoc ? trongDot(v.sau!) : null;
    if (canTruoc && truoc == null) continue; // chưa đến lượt

    if (homNay.isBefore(dot.tu)) {
      if (soNgay(homNay, dot.tu) <= _baoTruoc) them(TrangThai.sapToi, dot.tu);
      continue;
    }

    // Ngày làm lần tới: đếm từ lần làm trước, hoặc từ việc phải làm trước nó
    DateTime? lanToi;
    if (lan != null) {
      if (v.lap != null) lanToi = congNgay(lan, v.lap!);
    } else if (truoc != null) {
      lanToi = congNgay(truoc, v.cho);
    }
    // Rơi ra ngoài đợt: năm sau tính lại
    if (lanToi != null && lanToi.isAfter(dot.den)) lanToi = null;

    if (lan == homNay) {
      them(TrangThai.daXong, lanToi);
    } else if ((lan == null && truoc == null) ||
        (lanToi != null && !lanToi.isAfter(homNay))) {
      them(TrangThai.canLam, coHan ? dot.den : null);
    } else if (lanToi != null) {
      if (soNgay(homNay, lanToi) <= _baoTruoc) them(TrangThai.sapToi, lanToi);
    } else if (lan != null && soNgay(lan, homNay) < 7) {
      them(TrangThai.daXong); // xong trong tuần này: vẫn cho thấy
    }
  }
  return kq;
}

List<Viec> viecMoiNgay(Loai l, Vuon vuon, DateTime homNay) {
  final gd = giaiDoanCua(l, vuon, homNay)?.id;
  return [
    for (final v in l.viec)
      if (v.hangNgay && (v.giaiDoan.isEmpty || v.giaiDoan.contains(gd))) v,
  ];
}

// ================== GHÉP VỚI THỜI TIẾT ==================

/// Mưa từ chừng này mm/ngày thì dễ trôi phân (mưa vừa trở lên)
const _mmTroiPhan = 25;

/// Tổng mưa mấy ngày tới từ chừng này mm thì khoan tưới
const _mmKhoanTuoi = 20;

class LoiThoiTiet {
  final String cau;
  final bool nenLam; // true: hợp để làm; false: nên chờ
  const LoiThoiTiet(this.cau, this.nenLam);
}

const _thu = [
  'thứ Hai', 'thứ Ba', 'thứ Tư', 'thứ Năm', 'thứ Sáu', 'thứ Bảy', 'Chủ nhật',
];

String tenNgay(DateTime d, DateTime homNay) => switch (soNgay(homNay, d)) {
      0 => 'hôm nay',
      1 => 'ngày mai',
      _ => '${_thu[d.weekday - 1]} (${d.day}/${d.month})',
    };

bool _muaNhieu(DailyForecast d) =>
    d.rainMm != null ? d.rainMm! >= _mmTroiPhan : d.rain >= 80;

/// "Đến đợt bón phân, nhưng mai mưa to, bác chờ thứ Năm" — null nếu việc này
/// không phụ thuộc thời tiết hoặc chưa có dự báo.
LoiThoiTiet? ghepThoiTiet(Viec v, WeatherData? w, DateTime now) {
  if (w == null || v.loai == null) return null;
  final homNay = chiNgay(now);
  final ngay = [
    for (final d in w.daily)
      if (!chiNgay(d.date).isBefore(homNay)) d,
  ];
  if (ngay.isEmpty) return null;

  switch (v.loai) {
    case 'bonphan':
      // Hợp: ngày đó và ngày hôm sau đều không mưa nhiều
      for (var i = 0; i < ngay.length; i++) {
        final sau = i + 1 < ngay.length ? ngay[i + 1] : null;
        if (_muaNhieu(ngay[i]) || (sau != null && _muaNhieu(sau))) continue;
        if (i > 0) {
          final mua = _muaNhieu(ngay[0]) ? 'Hôm nay' : 'Ngày mai';
          return LoiThoiTiet(
              '$mua mưa nhiều, dễ trôi phân. Bác chờ '
              '${tenNgay(ngay[i].date, homNay)}.',
              false);
        }
        final coSoMm = ngay.every((d) => d.rainMm != null);
        if (coSoMm && ngay.fold(0.0, (t, d) => t + d.rainMm!) < 2) {
          return const LoiThoiTiet(
              'Mấy ngày tới hầu như không mưa. Đất khô thì tưới cho ẩm rồi '
              'hãy bón.',
              true);
        }
        return const LoiThoiTiet('Hôm nay hợp để bón phân.', true);
      }
      return const LoiThoiTiet(
          'Mấy ngày tới đều mưa nhiều, dễ trôi phân. Bác khoan bón.', false);

    case 'tuoi':
      if (ngay.any((d) => d.rainMm == null)) return null;
      final tong = ngay.fold(0.0, (t, d) => t + d.rainMm!);
      return tong >= _mmKhoanTuoi
          ? const LoiThoiTiet(
              'Mấy ngày tới có mưa. Bác chờ xem mưa đã đủ ướt gốc chưa rồi '
              'hãy tưới.',
              false)
          : null;

    case 'phoi':
      var rao = 0;
      while (rao < ngay.length && ngay[rao].rain <= 30) {
        rao++;
      }
      if (rao >= 2) {
        return LoiThoiTiet('Có $rao ngày ráo liền, hợp để hái và phơi.', true);
      }
      final kho = ngay.indexWhere((d) => d.rain <= 30);
      if (rao == 1) {
        return const LoiThoiTiet(
            'Hôm nay ráo nhưng mai có thể mưa. Nhớ sẵn bạt che.', false);
      }
      return LoiThoiTiet(
          kho > 0
              ? 'Hôm nay dễ mưa. Bác chờ ${tenNgay(ngay[kho].date, homNay)} '
                  'ráo hơn, đang phơi thì che bạt.'
              : 'Mấy ngày tới đều dễ mưa. Đang phơi thì nhớ che bạt.',
          false);
  }
  return null;
}
