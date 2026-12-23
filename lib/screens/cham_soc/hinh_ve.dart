import 'dart:math' as math;

import 'package:flutter/material.dart';

/// HÌNH VẼ MINH HOẠ DẤU HIỆU BỆNH — vẽ thẳng bằng mã nên không tốn dung
/// lượng, hiện ngay, phóng to không vỡ. Chỉ là hình gợi nhớ; có ảnh thật do
/// người chuyên môn cung cấp thì thay sau.
///
/// Tên hình ghi ở trường `hinh` trong cam_nang.json.
class HinhDauHieu extends StatelessWidget {
  final String hinh;
  const HinhDauHieu(this.hinh, {super.key});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 4 / 3,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: RepaintBoundary(child: CustomPaint(painter: _Ve(hinh))),
        ),
      );
}

const tenHinh = {
  'la_bot_cam', 'la_vang', 'la_nho', 'canh_hong', 'canh_lo', 'canh_kho',
  'trai_rep', 'heo_do', 'heo_mun', 'heo_chet', 'heo_ho', 'heo_tieu_chay',
  'heo_nam',
};

const _la = Color(0xFF3E8E41);
const _gan = Color(0xFF2B6A2F);
const _nau = Color(0xFF8D6E63);
const _nauDam = Color(0xFF5D4037);
const _hongHeo = Color(0xFFF4B6B6);
const _vienHeo = Color(0xFFB97777);

class _Ve extends CustomPainter {
  final String hinh;
  const _Ve(this.hinh);

  @override
  bool shouldRepaint(_Ve old) => old.hinh != hinh;

  // Vẽ trên khung 120 × 90 rồi phóng theo cỡ thật
  @override
  void paint(Canvas c, Size size) {
    final heo = hinh.startsWith('heo');
    c.drawRect(Offset.zero & size,
        Paint()..color = heo ? const Color(0xFFF3EEE6) : const Color(0xFFEAF4EA));
    c.scale(size.width / 120, size.height / 90);
    switch (hinh) {
      case 'la_bot_cam':
        _veLa(c, const Offset(60, 45), 98, 52, _la);
        for (final (x, y, r) in [
          (32.0, 40.0, 5.0), (46.0, 54.0, 6.5), (58.0, 33.0, 5.5),
          (71.0, 55.0, 5.0), (80.0, 38.0, 6.0), (92.0, 47.0, 3.5),
        ]) {
          c.drawCircle(Offset(x, y), r + 2, _to(const Color(0xFFF6D743)));
          _bui(c, Offset(x, y), r, const Color(0xFFE8740C), 14);
        }
      case 'la_vang':
        _veCanh(c, const Offset(60, 88), const Offset(60, 6), _nau, 3.5);
        for (final (y, m) in [
          (18.0, _la), (42.0, const Color(0xFFC9C93A)),
          (66.0, const Color(0xFFF2CF2E)),
        ]) {
          _veLa(c, Offset(34, y), 46, 20, m, goc: 0.25);
          _veLa(c, Offset(86, y), 46, 20, m, goc: math.pi - 0.25);
        }
      case 'la_nho':
        // trái: ngọn khoẻ; phải: ngọn lá nhỏ hẹp, đốt sít nhau
        _veCanh(c, const Offset(32, 88), const Offset(32, 8), _nau, 3);
        for (final y in [20.0, 48.0, 76.0]) {
          _veLa(c, Offset(17, y), 28, 17, _la, goc: 0.3);
          _veLa(c, Offset(47, y), 28, 17, _la, goc: math.pi - 0.3);
        }
        _veCanh(c, const Offset(92, 88), const Offset(92, 30), _nau, 3);
        for (final y in [34.0, 45.0, 56.0, 67.0, 78.0]) {
          _veLa(c, Offset(83, y), 17, 5, const Color(0xFFB9C94B), goc: 0.35);
          _veLa(c, Offset(101, y), 17, 5, const Color(0xFFB9C94B),
              goc: math.pi - 0.35);
        }
        c.drawLine(const Offset(66, 10), const Offset(66, 80),
            _net(const Color(0xFFB7CDB7), 1));
      case 'canh_hong':
        _canhCoLa(c, _la);
        _veCanh(c, const Offset(38, 45), const Offset(86, 45),
            const Color(0xFFF08CA6), 9);
        for (final x in [42.0, 52.0, 62.0, 72.0, 82.0]) {
          _bui(c, Offset(x, 45), 6, const Color(0xFFF9BBD0), 12);
        }
      case 'canh_lo':
        _veCanh(c, const Offset(4, 40), const Offset(64, 42), _nau, 8);
        _veCanh(c, const Offset(62, 42), const Offset(116, 54), _nauDam, 6);
        _veLa(c, const Offset(20, 24), 30, 15, _la, goc: 0.9);
        _veLa(c, const Offset(42, 22), 30, 15, _la, goc: 1.1);
        for (final (x, g) in [(82.0, 1.45), (98.0, 1.7), (110.0, 1.5)]) {
          _veLa(c, Offset(x, 70), 30, 9, const Color(0xFFA1887F), goc: g);
        }
        // lỗ đục và vòng khoanh cho dễ thấy
        c.drawCircle(const Offset(60, 43), 2.4, _to(Colors.black));
        c.drawCircle(const Offset(60, 43), 11, _net(const Color(0xFFC62828), 2.4));
      case 'canh_kho':
        _veCanh(c, const Offset(4, 45), const Offset(116, 45), _nauDam, 5);
        _veLa(c, const Offset(16, 27), 28, 15, _la, goc: 1.0);
        _veLa(c, const Offset(100, 66), 28, 11, const Color(0xFFA1887F),
            goc: 1.3);
        for (final (x, m) in [
          (40.0, const Color(0xFF6B8E23)), (62.0, const Color(0xFF5D3A1A)),
          (84.0, const Color(0xFF2B1B12)),
        ]) {
          for (final d in const [Offset(-6, -8), Offset(6, -8), Offset(-6, 8), Offset(6, 8)]) {
            c.drawCircle(Offset(x, 45) + d, 6, _to(m));
          }
        }
        c.drawCircle(const Offset(36, 38), 2.4, _to(_nauDam));
        c.drawCircle(const Offset(45, 54), 2.4, _to(_nauDam));
        c.drawCircle(const Offset(66, 82), 6, _to(const Color(0xFF2B1B12)));
      case 'trai_rep':
        _veCanh(c, const Offset(4, 30), const Offset(116, 30), _nau, 5);
        _veLa(c, const Offset(24, 60), 44, 24, _la, goc: 1.1);
        _bui(c, const Offset(22, 58), 13, const Color(0xFF1B1B1B), 46);
        for (final o in const [
          Offset(66, 40), Offset(80, 38), Offset(94, 40), Offset(72, 53),
          Offset(88, 53), Offset(80, 66),
        ]) {
          c.drawCircle(o, 8, _to(const Color(0xFF7CB342)));
        }
        for (final o in const [
          Offset(73, 40), Offset(87, 41), Offset(80, 50), Offset(68, 48),
          Offset(94, 50), Offset(78, 60),
        ]) {
          c.drawOval(Rect.fromCenter(center: o, width: 9, height: 6),
              _to(Colors.white));
          c.drawOval(Rect.fromCenter(center: o, width: 9, height: 6),
              _net(const Color(0xFFB0BEC5), 0.9));
        }
      case 'heo_do':
        _veHeo(c, tai: const Color(0xFFB0305A), bung: const Color(0xFFC2415F));
      case 'heo_mun':
        _veHeo(c);
        for (final o in const [
          Offset(16, 45), Offset(20, 52), Offset(14, 51),
          Offset(43, 80), Offset(52, 80), Offset(84, 80), Offset(93, 80),
        ]) {
          c.drawCircle(o, 3.2, _to(Colors.white));
          c.drawCircle(o, 3.2, _net(const Color(0xFFC62828), 1.6));
        }
        // nước dãi
        c.drawLine(const Offset(17, 56), const Offset(16, 68),
            _net(const Color(0xFF64B5F6), 2));
      case 'heo_chet':
        c.save();
        c.translate(120, 96);
        c.rotate(math.pi);
        _veHeo(c, mau: const Color(0xFFD9BDBD), matNham: true);
        c.restore();
      case 'heo_ho':
        _veHeo(c);
        for (final (r, a) in [(7.0, 0.5), (12.0, 0.45), (17.0, 0.4)]) {
          c.drawArc(Rect.fromCircle(center: const Offset(19, 47), radius: r),
              math.pi - a, a * 2, false, _net(const Color(0xFF1565C0), 2.4));
        }
      case 'heo_tieu_chay':
        _veHeo(c);
        for (final (x, y, r) in [
          (104.0, 50.0, 2.6), (106.0, 59.0, 3.0), (105.0, 69.0, 3.4),
        ]) {
          c.drawCircle(Offset(x, y), r, _to(const Color(0xFF9E7B22)));
        }
        c.drawOval(
            Rect.fromCenter(
                center: const Offset(106, 82), width: 22, height: 7),
            _to(const Color(0xFF9E7B22)));
      case 'heo_nam':
        _veHeo(c, nam: true, matNham: true);
        for (final (x, y, w) in [(16.0, 14.0, 10.0), (4.0, 2.0, 7.0)]) {
          c.drawPath(
              Path()
                ..moveTo(x, y)
                ..lineTo(x + w, y)
                ..lineTo(x, y + w)
                ..lineTo(x + w, y + w),
              _net(const Color(0xFF546E7A), 2.4));
        }
    }
  }

  Paint _to(Color m) => Paint()..color = m;
  Paint _net(Color m, double w) => Paint()
    ..color = m
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = w;

  void _veCanh(Canvas c, Offset a, Offset b, Color m, double w) =>
      c.drawLine(a, b, _net(m, w));

  void _canhCoLa(Canvas c, Color la) {
    _veCanh(c, const Offset(4, 45), const Offset(116, 45), _nau, 7);
    for (final x in [22.0, 104.0]) {
      _veLa(c, Offset(x, 24), 34, 17, la, goc: 1.2);
      _veLa(c, Offset(x, 66), 34, 17, la, goc: -1.2);
    }
  }

  /// Lá thon hai đầu, có gân giữa và gân bên
  void _veLa(Canvas c, Offset tam, double dai, double rong, Color mau,
      {double goc = 0}) {
    c.save();
    c.translate(tam.dx, tam.dy);
    c.rotate(goc);
    final d = dai / 2, r = rong * 0.68;
    final p = Path()
      ..moveTo(-d, 0)
      ..cubicTo(-d * 0.4, -r, d * 0.4, -r, d, 0)
      ..cubicTo(d * 0.4, r, -d * 0.4, r, -d, 0);
    c.drawPath(p, _to(mau));
    final gan = _net(Color.lerp(mau, _gan, 0.55)!, dai > 60 ? 1.6 : 0.9);
    c.drawLine(Offset(-d, 0), Offset(d * 0.94, 0), gan);
    if (dai > 40) {
      for (var i = -2; i <= 2; i++) {
        final x = d * 0.3 * i;
        final h = rong * (0.36 - 0.07 * i.abs());
        c.drawLine(Offset(x - 3, 0), Offset(x + 4, -h), gan);
        c.drawLine(Offset(x - 3, 0), Offset(x + 4, h), gan);
      }
    }
    c.restore();
  }

  /// Rắc hạt bụi (phấn, bồ hóng). Hạt giống cố định để hình không nhấp nháy
  void _bui(Canvas c, Offset tam, double r, Color m, int n) {
    final rd = math.Random(tam.dx.round() * 31 + tam.dy.round());
    for (var i = 0; i < n; i++) {
      final a = rd.nextDouble() * math.pi * 2;
      final k = math.sqrt(rd.nextDouble()) * r;
      c.drawCircle(tam + Offset(math.cos(a) * k, math.sin(a) * k),
          0.8 + rd.nextDouble() * 1.1, _to(m));
    }
  }

  /// Heo đứng quay đầu sang trái; [nam]: nằm bẹp
  void _veHeo(Canvas c,
      {Color mau = _hongHeo,
      Color? tai,
      Color? bung,
      bool nam = false,
      bool matNham = false}) {
    final vien = _net(_vienHeo, 1.6);
    if (nam) c.translate(0, 13);
    void hinh(Path p, Color m) {
      c.drawPath(p, _to(m));
      c.drawPath(p, vien);
    }

    if (!nam) {
      for (final x in [42.0, 51.0, 83.0, 92.0]) {
        hinh(
            Path()
              ..addRRect(RRect.fromRectAndRadius(
                  Rect.fromLTWH(x - 4, 58, 8, 22), const Radius.circular(2))),
            bung == null ? mau : Color.lerp(mau, bung, 0.45)!);
      }
    } else {
      for (final x in [40.0, 80.0]) {
        hinh(
            Path()
              ..addRRect(RRect.fromRectAndRadius(
                  Rect.fromLTWH(x, 64, 20, 6), const Radius.circular(3))),
            mau);
      }
    }
    // đuôi xoắn
    c.drawArc(Rect.fromCircle(center: const Offset(104, 38), radius: 4),
        2.4, 4.6, false, vien);
    // thân
    final than = Path()
      ..addOval(Rect.fromCenter(
          center: const Offset(68, 46), width: 70, height: 40));
    hinh(than, mau);
    if (bung != null) {
      c.save();
      c.clipPath(than);
      c.drawOval(
          Rect.fromCenter(center: const Offset(68, 64), width: 58, height: 22),
          _to(bung.withValues(alpha: 0.75)));
      c.restore();
      c.drawPath(than, vien);
    }
    // đầu, mõm
    hinh(
        Path()
          ..addOval(Rect.fromCenter(
              center: const Offset(33, 41), width: 32, height: 29)),
        mau);
    hinh(
        Path()
          ..addRRect(RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: const Offset(18, 46), width: 10, height: 13),
              const Radius.circular(4))),
        Color.lerp(mau, _vienHeo, 0.25)!);
    c.drawCircle(const Offset(16.5, 44), 1.1, _to(_nauDam));
    c.drawCircle(const Offset(16.5, 48.5), 1.1, _to(_nauDam));
    // tai
    hinh(
        Path()
          ..moveTo(34, 29)
          ..lineTo(45, 16)
          ..lineTo(49, 35)
          ..close(),
        tai ?? Color.lerp(mau, _vienHeo, 0.2)!);
    // mắt
    if (matNham) {
      c.drawLine(const Offset(25, 38), const Offset(30, 38), _net(_nauDam, 1.6));
    } else {
      c.drawCircle(const Offset(28, 38), 1.8, _to(_nauDam));
    }
  }
}
