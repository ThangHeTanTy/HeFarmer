import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hefarmer/screens/cham_soc/cam_nang_screen.dart';
import 'package:hefarmer/screens/cham_soc/dau_hieu.dart';
import 'package:hefarmer/screens/cham_soc/them_vuon.dart';
import 'package:hefarmer/screens/cham_soc/viec_screen.dart';
import 'package:hefarmer/screens/cham_soc_screen.dart';
import 'package:hefarmer/services/cham_soc.dart';
import 'package:hefarmer/services/cham_soc_store.dart';
import 'package:hefarmer/services/settings_service.dart';
import 'package:hefarmer/services/weather_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

final nay = DateTime(2027, 1, 5, 9); // giữa mùa khô, đầu tuần

WeatherData mua() => WeatherData(
      temperature: 27,
      humidity: 70,
      windSpeed: 8,
      rainProbability: 10,
      description: '',
      daily: [
        for (final (i, mm) in [30.0, 40.0, 2.0, 0.0].indexed)
          DailyForecast(congNgay(nay, i), 30, 20, 90, '', rainMm: mm),
      ],
      updatedAt: nay,
    );

final ray = Vuon(id: 'a', loai: 'caphe', ten: 'Rẫy sau nhà, 8 sào', namTrong: 2015);
final chuong = Vuon(
    id: 'h',
    loai: 'heo',
    ngayNhap: DateTime(2026, 12, 20),
    giaiDoan: 'nho',
    giaiDoanTu: DateTime(2026, 11, 1));

Widget khung(Widget child, {double scale = 1}) => MaterialApp(
      home: child,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: c!,
      ),
    );

Widget tab() => Scaffold(
    body: ChamSocScreen(bayGio: () => nay, taiThoiTiet: () async => mua()));

/// Cuộn tới khi thấy hẳn (không bị mép màn hình che)
Future<void> hien(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 250, scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(f);
  await t.pumpAndSettle();
}

void main() {
  late CamNang cn;
  final goi = <String>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();
    cn = await docCamNang();
    goi.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('hefarmer/goi'),
            (c) async {
      goi.add((c.arguments as Map)['so'] as String);
      return null;
    });
  });

  testWidgets('lần đầu: khai cà phê bằng 3 lần chạm rồi thấy việc tuần này',
      (t) async {
    await t.pumpWidget(khung(tab()));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Tôi trồng cà phê'));
    await t.pumpAndSettle();
    expect(find.text('Trồng từ 2024 trở về trước'), findsOneWidget);
    await t.tap(find.text('Đang cho trái'));
    await t.pump();
    await hien(t, find.text('Lưu'));
    await t.tap(find.text('Lưu'));
    await t.pumpAndSettle();
    expect(find.textContaining('CẦN LÀM'), findsOneWidget);
    expect(find.textContaining('Tỉa cành sau thu hoạch'), findsOneWidget);
    expect((await docVuon()).single.namTrong, 2024);
  });

  testWidgets('bấm Xong là lưu ngay, bấm nhầm thì hoàn lại', (t) async {
    await luuVuon([ray]);
    await t.pumpWidget(khung(tab()));
    await t.pumpAndSettle();
    final o = find.bySemanticsLabel('Đã làm xong Tỉa cành sau thu hoạch');
    await t.tap(o);
    await t.pumpAndSettle();
    expect((await docVuon()).single.lanCuoi('tia_sau_thu'), chiNgay(nay));
    expect(o, findsNothing);
    final hoan = find.descendant(
        of: find.byType(ListView),
        matching: find.widgetWithText(TextButton, 'Hoàn lại'));
    ScaffoldMessenger.of(t.element(hoan)).clearSnackBars();
    await hien(t, hoan);
    await t.tap(hoan);
    await t.pumpAndSettle();
    expect((await docVuon()).single.xong, isEmpty);
    expect(o, findsOneWidget);
  });

  testWidgets('việc bón phân có kèm lời khuyên theo thời tiết', (t) async {
    await luuVuon([ray.copyWith(namTrong: 2026)]); // cây năm hai
    await t.pumpWidget(khung(tab()));
    await t.pumpAndSettle();
    await hien(t, find.textContaining('Bón phân đợt 1'));
    expect(find.textContaining('Bác chờ thứ Năm (7/1)'), findsOneWidget);
    await t.tap(find.textContaining('Bón phân đợt 1'));
    await t.pumpAndSettle();
    expect(find.byType(ViecScreen), findsOneWidget);
    await hien(t, find.text('Đã làm xong'));
    await t.tap(find.text('Đã làm xong'));
    await t.pumpAndSettle();
    expect((await docVuon()).single.lanCuoi('bon_kho'), chiNgay(nay));
  });

  testWidgets('dấu hiệu khẩn: 3 chạm là tới nút gọi, hỏi số một lần',
      (t) async {
    t.view.physicalSize = const Size(400, 800); // cỡ điện thoại thường
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await luuVuon([chuong]);
    await t.pumpWidget(khung(tab()));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Thấy dấu hiệu lạ'));
    await t.pumpAndSettle();
    await t.tap(find.text('Heo chết đột ngột'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Gọi thú y NGAY'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '0905 123 456');
    await t.tap(find.text('Lưu số'));
    await t.pumpAndSettle();
    expect(goi, ['0905123456']);
    await t.tap(find.textContaining('Gọi thú y NGAY'));
    await t.pumpAndSettle();
    expect(goi.length, 2, reason: 'lần sau bấm là gọi luôn');
  });

  testWidgets('sửa tên vườn không làm đổi năm trồng, không mất ngày đã ghi',
      (t) async {
    await luuVuon([ray.danhDauXong('lam_co', DateTime(2026, 10, 1))]);
    await t.pumpWidget(khung(tab()));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Sửa'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Rẫy trên');
    await hien(t, find.text('Lưu'));
    await t.tap(find.text('Lưu'));
    await t.pumpAndSettle();
    final v = (await docVuon()).single;
    expect((v.ten, v.namTrong, v.xong.length), ('Rẫy trên', 2015, 1));
  });

  // ---- Chữ to nhất trên màn hình nhỏ: không được tràn ----
  for (final rong in [320.0, 360.0]) {
    for (final (ten, dung) in <(String, Widget Function())>[
      ('tab, chưa khai', tab),
      ('tab, có vườn và đàn', tab),
      ('khai cà phê', () => ThemVuonScreen(loai: cn.tim('caphe')!, cu: ray, homNay: nay)),
      ('khai heo', () => ThemVuonScreen(loai: cn.tim('heo')!, cu: chuong, homNay: nay)),
      for (final id in ['caphe', 'heo']) ...[
        ('cẩm nang $id', () => CamNangScreen(cn: cn, loai: cn.tim(id)!, dangO: 'nho')),
        ('dấu hiệu $id', () => DauHieuScreen(cn: cn, loai: cn.tim(id)!)),
      ],
    ]) {
      testWidgets('$ten: rộng $rong, chữ lớn nhất', (t) async {
        t.view.physicalSize = Size(rong, 700);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        if (ten.contains('có vườn')) await luuVuon([ray, chuong]);
        await t.pumpWidget(khung(dung(), scale: maxTextScale));
        await t.pumpAndSettle();
        for (var i = 0; i < 14; i++) {
          await t.drag(find.byType(ListView).first, const Offset(0, -500));
          await t.pump();
        }
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('mọi việc, mọi dấu hiệu, mọi trang: rộng $rong, chữ lớn nhất',
        (t) async {
      t.view.physicalSize = Size(rong, 6000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final l in cn.loai) {
        for (final v in l.viec) {
          await t.pumpWidget(khung(
              ViecScreen(
                  key: ValueKey(v.id),
                  cn: cn,
                  loai: l,
                  vuon: ray.danhDauXong(v.id, nay),
                  viec: v,
                  trangThai: TrangThai.canLam,
                  thoiTiet: ghepThoiTiet(v, mua(), nay)),
              scale: maxTextScale));
          expect(t.takeException(), isNull, reason: v.id);
        }
        for (final d in l.dauHieu) {
          await t.pumpWidget(khung(
              DauHieuChiTiet(key: ValueKey(d.id), cn: cn, loai: l, d: d),
              scale: maxTextScale));
          expect(t.takeException(), isNull, reason: d.id);
        }
        for (final tr in l.trang) {
          await t.pumpWidget(khung(
              CamNangScreen(key: ValueKey(tr.id), cn: cn, loai: l),
              scale: maxTextScale));
          await t.tap(find.text(tr.ten));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: tr.id);
          await t.pumpWidget(const SizedBox());
        }
      }
    });
  }
}
