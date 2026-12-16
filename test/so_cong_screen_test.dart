import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hefarmer/screens/so_cong/cham_cong.dart';
import 'package:hefarmer/screens/so_cong/dua_tien.dart';
import 'package:hefarmer/screens/so_cong/nguoi_lam.dart';
import 'package:hefarmer/screens/so_cong/viec_khoan.dart';
import 'package:hefarmer/screens/so_cong_screen.dart';
import 'package:hefarmer/services/price_service.dart';
import 'package:hefarmer/services/settings_service.dart';
import 'package:hefarmer/services/so_cong.dart';
import 'package:hefarmer/services/so_cong_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Kho trong bộ nhớ, chạy cùng luồng (để test giao diện chờ được)
SoCongStore khoMoi() =>
    SoCongStore.open(databaseFactoryFfiNoIsolate, inMemoryDatabasePath);

/// Sổ mẫu giống bản vẽ: vụ cà phê, 4 người
Future<({SoCongStore kho, Vu vu, int nam})> soMau() async {
  final kho = khoMoi();
  final homNay = todayKey();
  final id = await kho.taoVu(
      ten: 'Vụ cà phê 2026', donGia: 250000, batDau: shiftDay(homNay, -15));
  final nam = await kho.themNguoi(id, ten: 'Chú Năm', donGia: 250000);
  final tu = await kho.themNguoi(id, ten: 'Anh Tư', donGia: 280000);
  final bay = await kho.themNguoi(id, ten: 'Chị Bảy', donGia: 230000);
  final sau = await kho.themNguoi(id, ten: 'Cô Sáu', donGia: 230000);
  for (var i = 1; i <= 12; i++) {
    final d = shiftDay(homNay, -i);
    await kho.chamCong(nam, d, caNgay);
    await kho.chamCong(tu, d, i.isEven ? caNgay : nuaNgay);
    await kho.chamCong(sau, d, caNgay);
  }
  await kho.chamCong(bay, homNay, nuaNgay);
  final k = await kho.themKhoan(id,
      ten: 'Làm cỏ lô dưới', nguoiId: nam, soTien: 1500000);
  await kho.datXongKhoan(k, shiftDay(homNay, -8));
  await kho.themKhoan(id,
      ten: 'Tỉa cành lô trên', nguoiId: tu, soTien: 2000000);
  await kho.duaTien(nam,
      ngay: shiftDay(homNay, -11), soTien: 1000000, loai: LoaiDuaTien.ung);
  await kho.duaTien(nam,
      ngay: shiftDay(homNay, -6), soTien: 1000000, loai: LoaiDuaTien.ung);
  return (kho: kho, vu: (await kho.vu(id))!, nam: nam);
}

Widget app(Widget home, {double scale = 1.0}) => MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: home,
    );

/// Cuộn hết màn hình để vẽ mọi phần (lỗi tràn làm test thất bại)
Future<void> cuonHet(WidgetTester tester) async {
  final s = find.byType(Scrollable);
  if (s.evaluate().isEmpty) return;
  for (var i = 0; i < 8; i++) {
    await tester.drag(s.first, const Offset(0, -400), warnIfMissed: false);
    await tester.pump();
  }
}

void main() {
  sqfliteFfiInit();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appSettings.value = const AppSettings(soCong: true);
  });

  testWidgets('chưa có vụ: bắt đầu vụ đầu tiên', (tester) async {
    final kho = khoMoi();
    await tester.pumpWidget(app(Scaffold(body: SoCongScreen(store: kho))));
    await tester.pumpAndSettle();
    expect(find.text('Bắt đầu vụ'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Vụ tiêu 2026');
    await tester.enterText(find.byType(TextField).at(1), '220000');
    await tester.pump();
    expect(find.text('220.000'), findsOneWidget); // tự chèn dấu chấm
    expect(find.text('Hai trăm hai mươi nghìn đồng'), findsOneWidget);

    await tester.tap(find.text('Bắt đầu vụ'));
    await tester.pumpAndSettle();
    expect(find.text('Vụ tiêu 2026'), findsOneWidget);
    expect(find.textContaining('Chưa có ai'), findsOneWidget);
    expect((await kho.vuDangLam())!.donGia, 220000);
  });

  testWidgets('trang Sổ công: tổng tiền khớp sổ, nhắc sao lưu', (tester) async {
    final m = await soMau();
    await tester.pumpWidget(app(Scaffold(body: SoCongScreen(store: m.kho))));
    await tester.pumpAndSettle();
    final tv = (await m.kho.tongVu(m.vu.id))!;
    expect(find.text('${formatVnd(tv.conLai)} đ'), findsOneWidget);
    expect(find.text('Chưa sao lưu sổ lần nào'), findsOneWidget);
    expect(find.text('Chú Năm'), findsOneWidget);
    // Chú Năm: 12 công + khoán 1.500.000 − 2.000.000 = 2.500.000
    expect(find.text('2.500.000'), findsOneWidget);
  });

  testWidgets('chấm công: chạm là ghi ngay vào sổ', (tester) async {
    final m = await soMau();
    await tester.pumpWidget(app(ChamCongScreen(vu: m.vu, store: m.kho)));
    await tester.pumpAndSettle();
    expect(find.text('Hôm nay'), findsOneWidget);

    // Chú Năm là thẻ đầu tiên: bấm "Cả ngày"
    await tester.tap(find.text('Cả ngày').first);
    await tester.pumpAndSettle();
    final cong = await m.kho.congNgay(m.vu.id, todayKey());
    expect(cong[m.nam], caNgay);

    // sang ngày trước rồi quay lại
    await tester.tap(find.bySemanticsLabel('Ngày trước'));
    await tester.pumpAndSettle();
    expect(find.text('Đang sửa ngày cũ'), findsOneWidget);
  });

  testWidgets('đưa tiền: bấm số trên bàn phím to rồi lưu', (tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final m = await soMau();
    await tester.pumpWidget(app(Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        DuaTienScreen(vu: m.vu, store: m.kho, nguoiId: m.nam))),
            child: const Text('mở'),
          ),
        ),
      ),
    )));
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.tap(find.text('000'));
    await tester.tap(find.text('0'));
    await tester.tap(find.text('0'));
    await tester.pump();
    expect(find.text('500.000 đ'), findsOneWidget);
    expect(find.text('Năm trăm nghìn đồng'), findsOneWidget);

    await tester.tap(find.text('Lưu: Chú Năm ứng 500.000'));
    await tester.pumpAndSettle();
    final t = (await m.kho.tongVu(m.vu.id))!
        .nguoi
        .firstWhere((x) => x.nguoi.id == m.nam);
    expect(t.daDua, 2500000);
  });

  testWidgets('việc khoán: thêm, đánh dấu xong', (tester) async {
    final m = await soMau();
    await tester.pumpWidget(app(ViecKhoanScreen(vu: m.vu, store: m.kho)));
    await tester.pumpAndSettle();
    expect(find.text('Đang làm · chưa tính vào tiền công'), findsOneWidget);

    await tester.tap(find.text('Đánh dấu đã xong'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đã xong'));
    await tester.pumpAndSettle();
    expect(find.text('Đang làm · chưa tính vào tiền công'), findsNothing);
    final tv = (await m.kho.tongVu(m.vu.id))!;
    expect(
        tv.nguoi.firstWhere((x) => x.nguoi.ten == 'Anh Tư').tienKhoan, 2000000);
  });

  group('chữ lớn nhất không làm vỡ màn hình Sổ công', () {
    for (final width in [320.0, 360.0]) {
      testWidgets('rộng $width', (tester) async {
        tester.view.physicalSize = Size(width, 760);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final m = await soMau();
        final t = (await m.kho.tongVu(m.vu.id))!
            .nguoi
            .firstWhere((x) => x.nguoi.id == m.nam);
        final manHinh = <String, Widget>{
          'trang chính': Scaffold(body: SoCongScreen(store: m.kho)),
          'chấm công': ChamCongScreen(vu: m.vu, store: m.kho),
          'từng người': NguoiLamScreen(vu: m.vu, nguoiId: m.nam, store: m.kho),
          'phiếu công': PhieuCongScreen(vu: m.vu, tong: t),
          'đưa tiền': DuaTienScreen(vu: m.vu, store: m.kho, nguoiId: m.nam),
          'việc khoán': ViecKhoanScreen(vu: m.vu, store: m.kho),
        };
        for (final e in manHinh.entries) {
          await tester.pumpWidget(app(e.value, scale: maxTextScale),
              duration: Duration.zero);
          await tester.pumpAndSettle();
          await cuonHet(tester);
          expect(tester.takeException(), isNull, reason: e.key);
          await tester.pumpWidget(const SizedBox());
        }
      });
    }
  });
}
