import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hefarmer/screens/gia_screen.dart';
import 'package:hefarmer/services/settings_service.dart';

void main() {
  testWidgets('mở nhóm nào mới dựng nhóm đó, đổi qua lại không dựng lại',
      (t) async {
    final dung = <String, int>{};
    Widget man(int tick) => MaterialApp(
          home: Scaffold(
            body: GiaScreen(
              refreshTick: tick,
              dung: (n, k, _) {
                dung[n.name] = k;
                return Text('màn ${n.name}');
              },
            ),
          ),
        );
    await t.pumpWidget(man(0));
    expect(dung.keys, ['crop']);
    await t.tap(find.text('Vật tư'));
    await t.pump();
    expect(dung.keys, ['crop', 'inputs']);
    expect(find.text('màn inputs'), findsOneWidget);
    expect(find.text('màn crop'), findsNothing); // vẫn còn, chỉ ẩn đi
    final crop = dung['crop'];
    // Bấm lại vào tab Giá: chỉ nhóm đang xem được nhắc làm mới
    await t.pumpWidget(man(1));
    expect(dung['inputs'], 2);
    expect(dung['crop'], crop);
  });

  test('giữ nguyên khoá bộ nhớ đệm giá của bản cũ', () {
    expect(NhomGia.values.map((n) => n.name),
        ['crop', 'livestock', 'inputs', 'metals']);
  });

  for (final rong in [320.0, 360.0]) {
    testWidgets('hàng nút nhóm giá: rộng $rong, chữ lớn nhất', (t) async {
      t.view.physicalSize = Size(rong, 700);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        builder: (context, c) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(maxTextScale)),
            child: c!),
        home: Scaffold(body: GiaScreen(dung: (_, __, ___) => const SizedBox())),
      ));
      expect(t.takeException(), isNull);
      expect(t.getSize(find.byType(InkWell).first).height,
          greaterThanOrEqualTo(48));
    });
  }
}
