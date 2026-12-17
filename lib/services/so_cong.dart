/// SỔ CÔNG — ghi công người làm thuê trong vụ mùa.
///
/// Phần này chỉ có kiểu dữ liệu và phép tính (thuần Dart, test được); việc
/// đọc/ghi nằm ở so_cong_store.dart.
///
/// Quy tắc tính tiền (đã thống nhất khi thiết kế):
///  - Mỗi ngày công lưu luôn ĐƠN GIÁ của ngày đó: đổi giá giữa vụ thì chỉ
///    tính từ hôm đổi, ngày cũ giữ giá cũ.
///  - Nửa ngày = một nửa đơn giá.
///  - Việc khoán chỉ tính vào tiền công khi đã đánh dấu XONG.
///  - "Đưa tiền" gồm cả tiền ứng giữa vụ và tiền trả lúc chốt.
///  - Còn phải trả = tiền ngày công + tiền khoán đã xong − tiền đã đưa.
///  - Sổ để bà con tự theo dõi, không phải chứng từ.
library;

/// Một vụ mùa, ví dụ "Vụ cà phê 2026"
class Vu {
  final int id;
  final String ten;
  final String batDau; // yyyy-MM-dd
  final int donGia; // giá ngày công chung, mặc định cho người mới
  final String? ketThuc; // null = đang làm

  const Vu({
    required this.id,
    required this.ten,
    required this.batDau,
    required this.donGia,
    this.ketThuc,
  });

  bool get dangLam => ketThuc == null;
}

/// Người làm thuê trong một vụ
class NguoiLam {
  final int id;
  final int vuId;
  final String ten;
  final int donGia; // đơn giá ngày công riêng của người này
  final String sdt;
  final bool an; // đã ẩn (người đã có ngày công thì không xoá, chỉ ẩn)

  const NguoiLam({
    required this.id,
    required this.vuId,
    required this.ten,
    required this.donGia,
    this.sdt = '',
    this.an = false,
  });
}

/// Hệ số ngày công: cả ngày = 1, nửa ngày = 0,5. Nghỉ = không có dòng nào.
const caNgay = 1.0;
const nuaNgay = 0.5;

class NgayCong {
  final int nguoiId;
  final String ngay; // yyyy-MM-dd
  final double heSo;
  final int donGia; // đơn giá CỦA NGÀY ĐÓ

  const NgayCong({
    required this.nguoiId,
    required this.ngay,
    required this.heSo,
    required this.donGia,
  });

  int get tien => (heSo * donGia).round();
}

class ViecKhoan {
  final int id;
  final int vuId;
  final String ten;
  final int nguoiId; // người nhận (khoán cho nhóm: người đại diện)
  final int soTien;
  final String? xongNgay; // null = đang làm, chưa tính tiền

  const ViecKhoan({
    required this.id,
    required this.vuId,
    required this.ten,
    required this.nguoiId,
    required this.soTien,
    this.xongNgay,
  });

  bool get xong => xongNgay != null;
}

/// Lần đưa tiền: ứng trước hoặc trả công
enum LoaiDuaTien { ung, tra }

class DuaTien {
  final int id;
  final int nguoiId;
  final String ngay;
  final int soTien;
  final LoaiDuaTien loai;
  final String ghiChu;

  const DuaTien({
    required this.id,
    required this.nguoiId,
    required this.ngay,
    required this.soTien,
    required this.loai,
    this.ghiChu = '',
  });

  String get tenLoai => loai == LoaiDuaTien.ung ? 'Ứng' : 'Trả công';
}

/// Tổng hợp của một người
class TongNguoi {
  final NguoiLam nguoi;
  final List<NgayCong> ngayCong; // mới -> cũ
  final List<ViecKhoan> viecKhoan; // mọi việc khoán của người này
  final List<DuaTien> duaTien; // mới -> cũ

  TongNguoi({
    required this.nguoi,
    required this.ngayCong,
    required this.viecKhoan,
    required this.duaTien,
  });

  late final double soCong = ngayCong.fold(0.0, (s, c) => s + c.heSo);
  late final int tienCong = ngayCong.fold(0, (s, c) => s + c.tien);
  late final List<ViecKhoan> khoanXong =
      viecKhoan.where((k) => k.xong).toList();
  late final int tienKhoan = khoanXong.fold(0, (s, k) => s + k.soTien);
  late final int daDua = duaTien.fold(0, (s, d) => s + d.soTien);
  late final int daUng = duaTien
      .where((d) => d.loai == LoaiDuaTien.ung)
      .fold(0, (s, d) => s + d.soTien);

  int get tong => tienCong + tienKhoan;
  int get conLai => tong - daDua;

  /// Mọi ngày công cùng một đơn giá? (để phiếu ghi "12,5 × 250.000")
  int? get donGiaChung {
    if (ngayCong.isEmpty) return null;
    final g = ngayCong.first.donGia;
    return ngayCong.every((c) => c.donGia == g) ? g : null;
  }
}

/// Tổng hợp cả vụ
class TongVu {
  final Vu vu;
  final List<TongNguoi> nguoi; // người đang hiện (không ẩn) + người ẩn còn tiền

  TongVu(this.vu, this.nguoi);

  int get tong => nguoi.fold(0, (s, n) => s + n.tong);
  int get daDua => nguoi.fold(0, (s, n) => s + n.daDua);
  int get conLai => tong - daDua;
}

/// Gom dữ liệu thô thành tổng của từng người (thuần, test được).
/// Người đã ẩn chỉ còn hiện nếu vẫn còn tiền chưa trả hết.
TongVu tinhTongVu(
  Vu vu,
  List<NguoiLam> nguoi,
  List<NgayCong> cong,
  List<ViecKhoan> khoan,
  List<DuaTien> dua,
) {
  final ds = <TongNguoi>[];
  for (final n in nguoi) {
    final t = TongNguoi(
      nguoi: n,
      ngayCong: cong.where((c) => c.nguoiId == n.id).toList()
        ..sort((a, b) => b.ngay.compareTo(a.ngay)),
      viecKhoan: khoan.where((k) => k.nguoiId == n.id).toList(),
      duaTien: dua.where((d) => d.nguoiId == n.id).toList()
        ..sort((a, b) => b.ngay.compareTo(a.ngay) != 0
            ? b.ngay.compareTo(a.ngay)
            : b.id.compareTo(a.id)),
    );
    if (n.an && t.conLai == 0) continue;
    ds.add(t);
  }
  return TongVu(vu, ds);
}

// ---------- Định dạng ----------

/// 12.5 -> "12,5"; 12.0 -> "12"
String formatSoCong(double v) {
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toStringAsFixed(1).replaceAll('.', ',');
}

const _thu = [
  'Thứ Hai',
  'Thứ Ba',
  'Thứ Tư',
  'Thứ Năm',
  'Thứ Sáu',
  'Thứ Bảy',
  'Chủ nhật'
];

/// "2026-12-16" -> "Thứ Tư, 16/12"
String thuNgay(String key) {
  final d = DateTime.parse(key);
  return '${_thu[d.weekday - 1]}, ${ngayThang(key)}';
}

/// "2026-12-16" -> "16/12"
String ngayThang(String key) {
  final p = key.split('-');
  return '${p[2]}/${p[1]}';
}

/// "2026-12-16" -> "16/12/2026"
String ngayDayDu(String key) {
  final p = key.split('-');
  return '${p[2]}/${p[1]}/${p[0]}';
}

/// Đọc số tiền người dùng gõ: bỏ dấu chấm, phẩy, khoảng trắng, chữ "đ".
/// Trả về null nếu không phải số dương hợp lệ.
int? docSoTien(String s) {
  final digits = s.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty || digits.length > 12) return null;
  final v = int.parse(digits);
  return v > 0 ? v : null;
}
