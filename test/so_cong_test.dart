import 'package:flutter_test/flutter_test.dart';
import 'package:hefarmer/services/so_cong.dart';
import 'package:hefarmer/services/so_cong_store.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

SoCongStore moKho() =>
    SoCongStore.open(databaseFactoryFfi, inMemoryDatabasePath);

/// 13 ngày từ 01/12 đến 13/12
List<String> ngay13() =>
    [for (var d = 1; d <= 13; d++) '2026-12-${d.toString().padLeft(2, '0')}'];

void main() {
  sqfliteFfiInit();

  group('Tính tiền công (ví dụ trong bản vẽ)', () {
    late SoCongStore kho;
    setUp(() => kho = moKho());
    tearDown(() async => kho.close());

    test('Chú Năm: 12,5 công + khoán xong − 2 lần ứng = còn 2.625.000',
        () async {
      final vu = await kho.taoVu(
          ten: 'Vụ cà phê 2026', donGia: 250000, batDau: '2026-12-01');
      final nam = await kho.themNguoi(vu, ten: 'Chú Năm', donGia: 250000);
      final ngay = ngay13();
      for (final d in ngay.take(12)) {
        await kho.chamCong(nam, d, caNgay);
      }
      await kho.chamCong(nam, ngay[12], nuaNgay);
      final k = await kho.themKhoan(vu,
          ten: 'Làm cỏ lô dưới', nguoiId: nam, soTien: 1500000);
      await kho.datXongKhoan(k, '2026-12-08');
      await kho.duaTien(nam,
          ngay: '2026-12-05', soTien: 1000000, loai: LoaiDuaTien.ung);
      await kho.duaTien(nam,
          ngay: '2026-12-10', soTien: 1000000, loai: LoaiDuaTien.ung);

      final t = (await kho.tongVu(vu))!.nguoi.single;
      expect(t.soCong, 12.5);
      expect(t.tienCong, 3125000);
      expect(t.tienKhoan, 1500000);
      expect(t.daDua, 2000000);
      expect(t.conLai, 2625000);
      expect(t.donGiaChung, 250000);
      expect(t.ngayCong.first.ngay, '2026-12-13'); // mới -> cũ
    });

    test('đổi đơn giá giữa vụ: ngày đã chấm giữ giá cũ', () async {
      final vu =
          await kho.taoVu(ten: 'Vụ', donGia: 250000, batDau: '2026-12-01');
      final tu = await kho.themNguoi(vu, ten: 'Anh Tư', donGia: 250000);
      await kho.chamCong(tu, '2026-12-01', caNgay);
      await kho.suaNguoi(tu, ten: 'Anh Tư', donGia: 280000);
      await kho.chamCong(tu, '2026-12-02', caNgay);
      // sửa ngày cũ thành nửa ngày: vẫn theo giá cũ 250.000
      await kho.chamCong(tu, '2026-12-01', nuaNgay);

      final t = (await kho.tongVu(vu))!.nguoi.single;
      expect(t.tienCong, 125000 + 280000);
      expect(t.donGiaChung, isNull); // hai mức giá
    });

    test('bấm Nghỉ thì bỏ ngày công đó', () async {
      final vu =
          await kho.taoVu(ten: 'Vụ', donGia: 200000, batDau: '2026-12-01');
      final a = await kho.themNguoi(vu, ten: 'A', donGia: 200000);
      await kho.chamCong(a, '2026-12-01', caNgay);
      await kho.chamCong(a, '2026-12-01', null);
      expect((await kho.tongVu(vu))!.nguoi.single.tienCong, 0);
      expect(await kho.congNgay(vu, '2026-12-01'), isEmpty);
    });

    test('việc khoán chỉ tính khi đã xong', () async {
      final vu =
          await kho.taoVu(ten: 'Vụ', donGia: 200000, batDau: '2026-12-01');
      final a = await kho.themNguoi(vu, ten: 'A', donGia: 200000);
      final k =
          await kho.themKhoan(vu, ten: 'Tỉa cành', nguoiId: a, soTien: 2000000);
      expect((await kho.tongVu(vu))!.conLai, 0);
      await kho.datXongKhoan(k, '2026-12-09');
      expect((await kho.tongVu(vu))!.conLai, 2000000);
      await kho.datXongKhoan(k, null); // bấm nhầm, đặt lại đang làm
      expect((await kho.tongVu(vu))!.conLai, 0);
    });

    test('tổng vụ = cộng các người; trả hết thì còn 0', () async {
      final vu =
          await kho.taoVu(ten: 'Vụ', donGia: 230000, batDau: '2026-12-01');
      final sau = await kho.themNguoi(vu, ten: 'Cô Sáu', donGia: 230000);
      final bay = await kho.themNguoi(vu, ten: 'Chị Bảy', donGia: 230000);
      for (final d in ngay13().take(10)) {
        await kho.chamCong(sau, d, caNgay);
      }
      await kho.chamCong(bay, '2026-12-01', nuaNgay);
      await kho.duaTien(sau,
          ngay: '2026-12-11', soTien: 500000, loai: LoaiDuaTien.ung);
      final tv = (await kho.tongVu(vu))!;
      expect(tv.tong, 2300000 + 115000);
      expect(tv.daDua, 500000);
      expect(tv.conLai, 1800000 + 115000);

      await kho.duaTien(sau,
          ngay: '2026-12-12', soTien: 1800000, loai: LoaiDuaTien.tra);
      final t2 = (await kho.tongVu(vu))!
          .nguoi
          .firstWhere((n) => n.nguoi.ten == 'Cô Sáu');
      expect(t2.conLai, 0);
      expect(t2.daUng, 500000);
      expect(t2.duaTien.first.loai, LoaiDuaTien.tra); // mới nhất trước
    });
  });

  group('Người làm, vụ', () {
    late SoCongStore kho;
    setUp(() => kho = moKho());
    tearDown(() async => kho.close());

    test('bỏ người chưa có gì thì xoá hẳn; đã có công thì chỉ ẩn', () async {
      final vu =
          await kho.taoVu(ten: 'Vụ', donGia: 200000, batDau: '2026-12-01');
      final moi = await kho.themNguoi(vu, ten: 'Nhập nhầm', donGia: 200000);
      final cu = await kho.themNguoi(vu, ten: 'Đã làm', donGia: 200000);
      await kho.chamCong(cu, '2026-12-01', caNgay);

      expect(await kho.boNguoi(moi), isTrue);
      expect(await kho.boNguoi(cu), isFalse);
      final ds = await kho.nguoiCuaVu(vu);
      expect(ds.map((n) => n.ten), ['Đã làm']);
      expect(ds.single.an, isTrue);

      // người ẩn còn nợ tiền thì vẫn hiện trong tổng, không mất tiền của vụ
      expect((await kho.tongVu(vu))!.conLai, 200000);
      await kho.duaTien(cu,
          ngay: '2026-12-02', soTien: 200000, loai: LoaiDuaTien.tra);
      expect((await kho.tongVu(vu))!.nguoi, isEmpty);
    });

    test('kết thúc vụ, mở vụ mới giữ danh sách người làm', () async {
      final v1 = await kho.taoVu(
          ten: 'Vụ cà phê 2025', donGia: 220000, batDau: '2025-11-01');
      await kho.themNguoi(v1, ten: 'Chú Năm', donGia: 230000, sdt: '0901');
      final an = await kho.themNguoi(v1, ten: 'Đã nghỉ', donGia: 200000);
      await kho.chamCong(an, '2025-11-02', caNgay);
      await kho.boNguoi(an);

      await kho.ketThucVu(v1, '2026-01-20');
      expect(await kho.vuDangLam(), isNull);
      expect((await kho.vuCu()).single.ten, 'Vụ cà phê 2025');

      final v2 = await kho.taoVu(
          ten: 'Vụ cà phê 2026',
          donGia: 250000,
          batDau: '2026-12-01',
          giuNguoiTu: v1);
      expect((await kho.vuDangLam())!.id, v2);
      final ds = await kho.nguoiCuaVu(v2);
      expect(ds.map((n) => n.ten), ['Chú Năm']); // người đã ẩn không chép
      expect(ds.single.donGia, 230000);
      expect(ds.single.sdt, '0901');
      expect((await kho.tongVu(v2))!.tong, 0);
    });
  });

  group('Sao lưu, khôi phục', () {
    test('xuất rồi khôi phục sang máy khác: y nguyên', () async {
      final a = moKho();
      final vu = await a.taoVu(
          ten: 'Vụ cà phê 2026', donGia: 250000, batDau: '2026-12-01');
      final nam = await a.themNguoi(vu, ten: 'Chú Năm', donGia: 250000);
      await a.chamCong(nam, '2026-12-01', caNgay);
      await a.chamCong(nam, '2026-12-02', nuaNgay);
      final k =
          await a.themKhoan(vu, ten: 'Làm cỏ', nguoiId: nam, soTien: 1500000);
      await a.datXongKhoan(k, '2026-12-02');
      await a.duaTien(nam,
          ngay: '2026-12-02',
          soTien: 300000,
          loai: LoaiDuaTien.ung,
          ghiChu: 'tiền xăng');
      final file = await a.xuatSaoLuu();
      await a.close();

      final b = moKho();
      await b.taoVu(ten: 'Sổ cũ sẽ bị thay', donGia: 1, batDau: '2026-01-01');
      final tt = SoCongStore.docSaoLuu(file);
      expect(tt.soVu, 1);
      expect(tt.soNguoi, 1);
      await b.khoiPhuc(tt);
      final vu2 = (await b.vuDangLam())!;
      expect(vu2.ten, 'Vụ cà phê 2026');
      final t = (await b.tongVu(vu2.id))!.nguoi.single;
      expect(t.tienCong, 375000);
      expect(t.tienKhoan, 1500000);
      expect(t.conLai, 375000 + 1500000 - 300000);
      expect(t.duaTien.single.ghiChu, 'tiền xăng');
      // ghi tiếp sau khi khôi phục vẫn chạy (id tự tăng không đụng nhau)
      await b.themNguoi(vu2.id, ten: 'Người mới', donGia: 200000);
      expect((await b.nguoiCuaVu(vu2.id)).length, 2);
      await b.close();
    });

    test('file lạ, file hỏng, file bản mới hơn: báo rõ, không ghi gì', () {
      expect(() => SoCongStore.docSaoLuu('xin chào'), throwsFormatException);
      expect(() => SoCongStore.docSaoLuu('{"dinhDang":"khac"}'),
          throwsFormatException);
      expect(
          () => SoCongStore.docSaoLuu(
              '{"dinhDang":"hefarmer-so-cong","phienBan":99}'),
          throwsA(isA<FormatException>()
              .having((e) => e.message, 'message', contains('mới hơn'))));
      expect(
          () => SoCongStore.docSaoLuu(
              '{"dinhDang":"hefarmer-so-cong","phienBan":1,'
              '"vu":[{"id":1,"ten":"x","bat_dau":"2026-12-01","don_gia":1,"cot_la":1}]}'),
          throwsFormatException);
      expect(
          () => SoCongStore.docSaoLuu(
              '{"dinhDang":"hefarmer-so-cong","phienBan":1,'
              '"vu":[{"id":"mot","ten":"x"}]}'),
          throwsFormatException);
    });
  });

  group('Định dạng', () {
    test('số công, ngày, số tiền gõ vào', () {
      expect(formatSoCong(12.5), '12,5');
      expect(formatSoCong(11), '11');
      expect(thuNgay('2026-12-16'), 'Thứ Tư, 16/12');
      expect(thuNgay('2026-12-20'), 'Chủ nhật, 20/12');
      expect(ngayDayDu('2026-12-16'), '16/12/2026');
      expect(docSoTien('1.500.000 đ'), 1500000);
      expect(docSoTien('250,000'), 250000);
      expect(docSoTien(''), isNull);
      expect(docSoTien('0'), isNull);
    });
  });
}
