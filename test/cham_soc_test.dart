import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hefarmer/screens/cham_soc/hinh_ve.dart';
import 'package:hefarmer/services/cham_soc.dart';
import 'package:hefarmer/services/cham_soc_store.dart';
import 'package:hefarmer/services/settings_service.dart';
import 'package:hefarmer/services/weather_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tool/ban_duyet.dart';

final cn = CamNang.tryParse(File(camNangAsset).readAsStringSync())!;
final caphe = cn.tim('caphe')!;
final heo = cn.tim('heo')!;

Vuon ray({int nam = 2015, Map<String, List<DateTime>> xong = const {}}) =>
    Vuon(id: 'a', loai: 'caphe', namTrong: nam, xong: xong);

TrangThai? tt(Loai l, Vuon v, DateTime d, String viec) {
  for (final x in tinhViec(l, v, d)) {
    if (x.viec.id == viec) return x.trangThai;
  }
  return null;
}

DateTime? ngay(Loai l, Vuon v, DateTime d, String viec) =>
    tinhViec(l, v, d).where((x) => x.viec.id == viec).firstOrNull?.ngay;

WeatherData troi(DateTime tu, List<(int, double?)> mua) => WeatherData(
      temperature: 27,
      humidity: 70,
      windSpeed: 8,
      rainProbability: 10,
      description: '',
      daily: [
        for (final (i, (pt, mm)) in mua.indexed)
          DailyForecast(congNgay(tu, i), 30, 20, pt, '', rainMm: mm),
      ],
      updatedAt: tu,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('file cẩm nang', () {
    test('mọi chỗ trỏ tới nhau đều có thật, mục nào cũng có nguồn', () {
      for (final l in cn.loai) {
        final viec = {for (final v in l.viec) v.id};
        final gd = {for (final g in l.giaiDoan) g.id};
        expect(viec.length, l.viec.length, reason: 'trùng id việc');
        for (final v in l.viec) {
          expect(v.giaiDoan.every(gd.contains), isTrue, reason: v.id);
          expect(v.dauHieu.every((d) => l.timDauHieu(d) != null), isTrue);
          expect(v.sau == null || viec.contains(v.sau), isTrue);
          expect(v.sau == null || v.cho > 0, isTrue, reason: v.id);
          expect([null, 'bonphan', 'tuoi', 'phoi'], contains(v.loai));
          expect(v.hangNgay || v.cach.isNotEmpty, isTrue, reason: v.id);
        }
        for (final ids in [
          for (final v in l.viec) v.nguon,
          for (final t in l.trang) t.nguon,
          for (final d in l.dauHieu) d.nguon,
        ]) {
          expect(ids, isNotEmpty);
          expect(cn.nguonCua(ids).length, ids.length);
        }
        for (final d in l.dauHieu) {
          expect(tenHinh, contains(d.hinh));
          expect(d.lamNgay, isNotEmpty);
          expect(d.khaNang, isNotEmpty);
        }
      }
    });

    test('bản in để duyệt khớp với cẩm nang', () {
      expect(File('docs/CHAM_SOC_DUYET.md').readAsStringSync(), soanBanDuyet(),
          reason: 'Chạy lại: dart run tool/ban_duyet.dart');
    });

    test('không ghi liều thuốc, liều phân', () {
      final text = File(camNangAsset).readAsStringSync();
      expect(
          RegExp(r'\d+\s*(ml|cc|mg|g|gam|kg|lít)\s*/', caseSensitive: false)
              .allMatches(text)
              .map((m) => m.group(0)),
          isEmpty);
    });

    test('dấu hiệu khẩn của heo: báo thú y, không bán, không mổ', () {
      final khan = heo.dauHieu.where((d) => d.mucDo == MucDo.khan);
      expect(khan.length, 3);
      for (final d in khan) {
        final t = d.lamNgay.join(' ').toLowerCase();
        expect(t, contains('gọi thú y'));
        expect(t, contains('không mổ'));
        expect(t, contains('bán'));
      }
    });

    test('file hỏng hoặc khác phiên bản thì trả về null', () {
      expect(CamNang.tryParse('xin chào'), isNull);
      expect(CamNang.tryParse('{"schema":99}'), isNull);
      expect(CamNang.tryParse('{"schema":1,"version":2}'), isNull);
    });
  });

  group('giai đoạn', () {
    test('cây tự lên tuổi theo năm', () {
      final v = ray(nam: 2026);
      String? o(int nam) => giaiDoanCua(caphe, v, DateTime(nam, 6))?.id;
      expect([o(2026), o(2027), o(2028), o(2029), o(2040)],
          ['nam1', 'nam2', 'nam3', 'kinhdoanh', 'kinhdoanh']);
    });

    test('heo theo cỡ bác chọn, 30 ngày sau thì hỏi lại', () {
      final v = Vuon(
          id: 'h', loai: 'heo', giaiDoan: 'nho', giaiDoanTu: DateTime(2026, 1, 1));
      expect(giaiDoanCua(heo, v, DateTime(2026, 3))?.id, 'nho');
      expect(nenHoiLaiCo(heo, v, DateTime(2026, 1, 30)), isFalse);
      expect(nenHoiLaiCo(heo, v, DateTime(2026, 1, 31)), isTrue);
      expect(nenHoiLaiCo(heo, v.copyWith(giaiDoan: 'lon'), DateTime(2026, 9)),
          isFalse);
    });
  });

  group('việc theo tháng', () {
    test('chưa tới thì báo trước 30 ngày, tới thì cần làm, qua thì thôi', () {
      expect(tt(caphe, ray(), DateTime(2026, 11, 30), 'tia_sau_thu'), isNull);
      expect(tt(caphe, ray(), DateTime(2026, 12, 23), 'tia_sau_thu'),
          TrangThai.sapToi);
      expect(ngay(caphe, ray(), DateTime(2026, 12, 23), 'tia_sau_thu'),
          DateTime(2027, 1, 1));
      expect(tt(caphe, ray(), DateTime(2027, 1, 1), 'tia_sau_thu'),
          TrangThai.canLam);
      expect(ngay(caphe, ray(), DateTime(2027, 1, 1), 'tia_sau_thu'),
          DateTime(2027, 2, 28));
      expect(tt(caphe, ray(), DateTime(2027, 2, 28, 23), 'tia_sau_thu'),
          TrangThai.canLam);
      expect(tt(caphe, ray(), DateTime(2027, 3, 1), 'tia_sau_thu'), isNull);
    });

    test('làm rồi thì thôi nhắc, sang năm nhắc lại', () {
      final v = ray().danhDauXong('tia_sau_thu', DateTime(2027, 1, 10, 15));
      expect(tt(caphe, v, DateTime(2027, 1, 10), 'tia_sau_thu'),
          TrangThai.daXong);
      expect(tt(caphe, v, DateTime(2027, 1, 16), 'tia_sau_thu'),
          TrangThai.daXong);
      expect(tt(caphe, v, DateTime(2027, 1, 17), 'tia_sau_thu'), isNull);
      expect(tt(caphe, v, DateTime(2028, 1, 2), 'tia_sau_thu'),
          TrangThai.canLam);
    });

    test('đúng giai đoạn mới nhắc', () {
      final d = DateTime(2026, 7, 10);
      expect(tt(caphe, ray(nam: 2026), d, 'bon_giua_mua'), isNull);
      expect(tt(caphe, ray(nam: 2026), d, 'bon_moi_1'), TrangThai.canLam);
      expect(tt(caphe, ray(nam: 2025), d, 'bon_giua_mua'), TrangThai.canLam);
      expect(tt(caphe, ray(nam: 2025), d, 'tia_giua_mua'), isNull);
    });

    test('đợt vắt qua năm mới', () {
      final l = Loai(
        id: 'x', ten: '', icon: '', laCay: true, phamVi: '',
        giaiDoan: const [], trang: const [], dauHieu: const [],
        viec: const [Viec(id: 'v', ten: '', icon: '', tom: '', thang: (11, 1))],
      );
      for (final d in [DateTime(2026, 11, 1), DateTime(2027, 1, 31)]) {
        expect(tt(l, ray(), d, 'v'), TrangThai.canLam);
        expect(ngay(l, ray(), d, 'v'), DateTime(2027, 1, 31));
      }
      expect(tt(l, ray(), DateTime(2027, 2, 1), 'v'), isNull);
      final xong = ray().danhDauXong('v', DateTime(2026, 11, 20));
      expect(tt(l, xong, DateTime(2027, 1, 5), 'v'), isNull,
          reason: 'cùng một đợt dù đã sang năm');
    });

    test('tưới nhắc lại: chỉ sau khi tưới đợt đầu, cách 25 ngày', () {
      expect(tt(caphe, ray(), DateTime(2027, 1, 20), 'tuoi_lap'), isNull);
      var v = ray().danhDauXong('tuoi_dau', DateTime(2027, 1, 20));
      expect(tt(caphe, v, DateTime(2027, 1, 21), 'tuoi_lap'), TrangThai.sapToi);
      expect(ngay(caphe, v, DateTime(2027, 1, 21), 'tuoi_lap'),
          DateTime(2027, 2, 14));
      expect(tt(caphe, v, DateTime(2027, 2, 14), 'tuoi_lap'), TrangThai.canLam);
      v = v.danhDauXong('tuoi_lap', DateTime(2027, 2, 16));
      expect(ngay(caphe, v, DateTime(2027, 2, 17), 'tuoi_lap'),
          DateTime(2027, 3, 13));
      // Lần tới rơi ra ngoài mùa khô -> thôi, năm sau tính lại
      v = v.danhDauXong('tuoi_lap', DateTime(2027, 4, 20));
      expect(tt(caphe, v, DateTime(2027, 4, 29), 'tuoi_lap'), isNull);
    });
  });

  test('bón phân mùa khô: cùng lần tưới thứ hai, chỉ một lần', () {
    final d = DateTime(2027, 1, 20);
    expect(tt(caphe, ray(), d, 'bon_kho'), isNull);
    var v = ray().danhDauXong('tuoi_dau', d);
    expect(ngay(caphe, v, d, 'bon_kho'), DateTime(2027, 2, 14));
    expect(tt(caphe, v, DateTime(2027, 2, 14), 'bon_kho'), TrangThai.canLam);
    v = v.danhDauXong('bon_kho', DateTime(2027, 2, 14));
    expect(tt(caphe, v, DateTime(2027, 3, 10), 'bon_kho'), isNull);
    // Cây chưa cho trái không có việc tưới ra hoa: nhắc thẳng
    expect(tt(caphe, ray(nam: 2026), d, 'bon_kho'), TrangThai.canLam);
  });

  group('việc của đàn heo', () {
    final v = Vuon(
        id: 'h', loai: 'heo', ngayNhap: DateTime(2026, 12, 23), giaiDoan: 'nho');

    test('theo ngày đem về', () {
      expect(tt(heo, v, DateTime(2026, 12, 23), 'cach_ly'), TrangThai.canLam);
      expect(tt(heo, v, DateTime(2026, 12, 23), 'tay_giun'), TrangThai.sapToi);
      expect(tt(heo, v, DateTime(2026, 12, 30), 'tay_giun'), TrangThai.canLam);
      expect(tt(heo, v, DateTime(2027, 1, 12), 'cach_ly'), TrangThai.canLam);
      expect(tt(heo, v, DateTime(2027, 1, 13), 'cach_ly'), isNull);
      expect(tt(heo, v, DateTime(2027, 1, 13), 'nhap_dan'), TrangThai.canLam);
    });

    test('nuôi lâu rồi (không có ngày đem về) thì bỏ các việc heo mới', () {
      const cu = Vuon(id: 'h', loai: 'heo', giaiDoan: 'lon');
      final ds = tinhViec(heo, cu, DateTime(2027, 1, 1));
      expect(ds.map((x) => x.viec.id),
          ['khu_trung_trong', 'khu_trung_ngoai', 'ngung_thuoc']);
    });

    test('việc lặp lại mỗi tuần', () {
      final x = v.danhDauXong('khu_trung_trong', DateTime(2027, 1, 1));
      expect(tt(heo, x, DateTime(2027, 1, 1), 'khu_trung_trong'),
          TrangThai.daXong);
      expect(tt(heo, x, DateTime(2027, 1, 2), 'khu_trung_trong'),
          TrangThai.sapToi);
      expect(tt(heo, x, DateTime(2027, 1, 8), 'khu_trung_trong'),
          TrangThai.canLam);
    });

    test('việc mỗi ngày nằm riêng, không lẫn vào việc cần bấm xong', () {
      expect(viecMoiNgay(heo, v, DateTime(2027, 1, 1)).length, 2);
      expect(tt(heo, v, DateTime(2027, 1, 1), 'don_phan'), isNull);
    });
  });

  test('đánh dấu nhầm thì hoàn lại được, giữ các lần trước', () {
    var v = ray()
        .danhDauXong('lam_co', DateTime(2026, 5, 1))
        .danhDauXong('lam_co', DateTime(2026, 6, 5, 8))
        .danhDauXong('lam_co', DateTime(2026, 6, 5, 9)); // bấm hai lần
    expect(v.xong['lam_co'], [DateTime(2026, 5, 1), DateTime(2026, 6, 5)]);
    v = v.boDanhDau('lam_co');
    expect(v.lanCuoi('lam_co'), DateTime(2026, 5, 1));
    v = v.boDanhDau('lam_co').boDanhDau('lam_co');
    expect(v.xong, isEmpty);
  });

  group('ghép thời tiết', () {
    final bon = caphe.viec.firstWhere((v) => v.id == 'bon_dau_mua');
    final d = DateTime(2026, 5, 4); // thứ Hai

    test('bón phân: mưa to thì chỉ ngày nên chờ tới', () {
      var l = ghepThoiTiet(bon, troi(d, [(90, 3), (90, 40), (90, 5), (80, 4)]), d)!;
      expect(l.nenLam, isFalse);
      expect(l.cau, 'Ngày mai mưa nhiều, dễ trôi phân. Bác chờ thứ Tư (6/5).');
      l = ghepThoiTiet(bon, troi(d, [(90, 30), (90, 5), (60, 5)]), d)!;
      expect(l.cau, 'Hôm nay mưa nhiều, dễ trôi phân. Bác chờ ngày mai.');
      l = ghepThoiTiet(bon, troi(d, [(90, 30), (90, 50)]), d)!;
      expect(l.cau, contains('khoan bón'));
    });

    test('bón phân: mưa lất phất thì hợp, khô hẳn thì nhắc tưới ẩm', () {
      // Tây Nguyên mùa mưa ngày nào cũng 90% có mưa: phải nhìn số mm
      var l = ghepThoiTiet(bon, troi(d, [(95, 6), (95, 8), (90, 4)]), d)!;
      expect(l.nenLam, isTrue);
      expect(l.cau, 'Hôm nay hợp để bón phân.');
      l = ghepThoiTiet(bon, troi(d, [(5, 0), (5, 0), (5, 0)]), d)!;
      expect(l.cau, contains('tưới cho ẩm'));
    });

    test('dự báo của hôm qua (bộ nhớ đệm) thì bỏ ngày đã qua', () {
      final w = troi(d, [(95, 60), (40, 4), (40, 3)]);
      expect(ghepThoiTiet(bon, w, congNgay(d, 1))!.nenLam, isTrue);
      expect(ghepThoiTiet(bon, w, congNgay(d, 9)), isNull);
    });

    test('phơi và tưới', () {
      final hai = caphe.viec.firstWhere((v) => v.id == 'thu_hoach');
      expect(ghepThoiTiet(hai, troi(d, [(10, 0), (20, 0), (70, 9)]), d)!.cau,
          contains('2 ngày ráo'));
      expect(ghepThoiTiet(hai, troi(d, [(70, 9), (70, 9), (10, 0)]), d)!.cau,
          contains('thứ Tư (6/5)'));
      expect(ghepThoiTiet(hai, troi(d, [(70, 9)]), d)!.nenLam, isFalse);
      final tuoi = caphe.viec.firstWhere((v) => v.id == 'tuoi_dau');
      expect(ghepThoiTiet(tuoi, troi(d, [(80, 15), (80, 12)]), d)!.nenLam,
          isFalse);
      expect(ghepThoiTiet(tuoi, troi(d, [(5, 0), (5, 1)]), d), isNull);
    });
  });

  group('kho', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      quenCamNang();
    });

    test('lưu rồi đọc lại vườn, đàn', () async {
      await luuVuon([
        ray().danhDauXong('lam_co', DateTime(2026, 5, 1)),
        Vuon(
            id: 'h',
            loai: 'heo',
            ten: 'Chuồng dưới',
            ngayNhap: DateTime(2026, 12, 1),
            giaiDoan: 'nho',
            giaiDoanTu: DateTime(2026, 12, 2)),
      ]);
      final ds = await docVuon();
      expect(ds[0].namTrong, 2015);
      expect(ds[0].lanCuoi('lam_co'), DateTime(2026, 5, 1));
      expect(ds[1].ten, 'Chuồng dưới');
      expect(ds[1].ngayNhap, DateTime(2026, 12, 1));
      expect(ds[1].giaiDoanTu, DateTime(2026, 12, 2));
    });

    test('số thú y và khuyến nông giữ riêng, bỏ dấu cách', () async {
      await luuSoDienThoai(heo, '0905 123.456');
      expect(await docSoDienThoai(heo), '0905123456');
      expect(await docSoDienThoai(caphe), '');
    });

    test('cẩm nang mới trên máy chủ: chỉ nhận bản mới hơn, hỏi 1 lần/ngày',
        () async {
      final goc = File(camNangAsset).readAsStringSync();
      String ban(int v) =>
          goc.replaceFirst('"version": ${cn.version}', '"version": $v');
      final d = DateTime(2027, 1, 1);
      expect(await capNhatCamNang(tai: (_) async => null, now: d), isNull);
      expect(await capNhatCamNang(tai: (_) async => ban(1), now: d), isNull);
      expect(
          await capNhatCamNang(
              tai: (_) async => fail('hôm nay hỏi rồi'), now: d),
          isNull);
      expect(
          await capNhatCamNang(
              tai: (_) async => '<html>lỗi', now: congNgay(d, 1)),
          isNull);
      final moi = await capNhatCamNang(
          tai: (_) async => ban(2099010100), now: congNgay(d, 2));
      expect(moi?.version, 2099010100);
      expect((await docCamNang()).version, 2099010100);
    });

    test('nhắc mỗi tuần một lần, ban ngày, khi đã bật và có việc', () async {
      final t2 = DateTime(2027, 1, 4, 7); // thứ Hai
      expect(await cauNhacTuan(now: t2), isNull, reason: 'chưa bật');
      await setChamSoc(true);
      expect(await cauNhacTuan(now: t2), isNull, reason: 'chưa khai vườn');
      expect(await canNhacChamSoc(), isFalse);
      await luuVuon([ray()]);
      expect(await canNhacChamSoc(), isTrue);
      expect(await cauNhacTuan(now: DateTime(2027, 1, 4, 3)), isNull);
      final n = (await cauNhacTuan(now: t2))!;
      expect(n.tieuDe, 'Tuần này có 4 việc chăm sóc');
      expect(n.noiDung, contains('Tỉa cành sau thu hoạch'));
      await ghiDaNhacTuan(now: t2);
      expect(await cauNhacTuan(now: DateTime(2027, 1, 10, 19)), isNull,
          reason: 'Chủ nhật vẫn cùng tuần');
      expect(await cauNhacTuan(now: DateTime(2027, 1, 11, 7)), isNotNull);
      await setChamSoc(false);
      expect(await cauNhacTuan(now: DateTime(2027, 1, 18, 7)), isNull);
    });
  });
}
