import 'package:flutter/material.dart';

/// Uygulamanın logosu: tilki. Hem uygulama içinde hem de
/// ikon üretiminde (tool/export_icon_test.dart) aynı çizim kullanılır.
class FoxLogo extends StatelessWidget {
  const FoxLogo({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: const CustomPaint(painter: FoxPainter()),
      );
}

class FoxPainter extends CustomPainter {
  const FoxPainter();

  static const orange = Color(0xFFFF8A1F);
  static const orangeDark = Color(0xFFE0650B);
  static const cream = Color(0xFFFFF4E6);
  static const ink = Color(0xFF2B1D14);
  static const earInner = Color(0xFF5A2E12);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    Offset p(double x, double y) => Offset(x * s, y * s);
    Paint fill(Color c) => Paint()
      ..color = c
      ..isAntiAlias = true;

    // Kulaklar
    for (final m in [1.0, -1.0]) {
      double x(double v) => m == 1 ? v : 1 - v;
      final ear = Path()
        ..moveTo(x(0.13) * s, 0.47 * s)
        ..quadraticBezierTo(x(0.12) * s, 0.16 * s, x(0.20) * s, 0.06 * s)
        ..quadraticBezierTo(x(0.34) * s, 0.12 * s, x(0.47) * s, 0.30 * s)
        ..close();
      canvas.drawPath(ear, fill(orangeDark));
      final inner = Path()
        ..moveTo(x(0.19) * s, 0.40 * s)
        ..quadraticBezierTo(x(0.18) * s, 0.22 * s, x(0.22) * s, 0.15 * s)
        ..quadraticBezierTo(x(0.31) * s, 0.20 * s, x(0.38) * s, 0.30 * s)
        ..close();
      canvas.drawPath(inner, fill(earInner));
    }

    // Kafa
    final head = Path()
      ..moveTo(p(0.50, 0.24).dx, p(0.50, 0.24).dy)
      ..cubicTo(0.70 * s, 0.24 * s, 0.86 * s, 0.32 * s, 0.92 * s, 0.52 * s)
      ..cubicTo(0.95 * s, 0.62 * s, 0.70 * s, 0.80 * s, 0.50 * s, 0.92 * s)
      ..cubicTo(0.30 * s, 0.80 * s, 0.05 * s, 0.62 * s, 0.08 * s, 0.52 * s)
      ..cubicTo(0.14 * s, 0.32 * s, 0.30 * s, 0.24 * s, 0.50 * s, 0.24 * s)
      ..close();
    canvas.drawPath(head, fill(orange));

    // Beyaz yanaklar ve ağız bölgesi
    final mask = Path()
      ..moveTo(0.09 * s, 0.55 * s)
      ..cubicTo(0.22 * s, 0.53 * s, 0.38 * s, 0.56 * s, 0.50 * s, 0.68 * s)
      ..cubicTo(0.62 * s, 0.56 * s, 0.78 * s, 0.53 * s, 0.91 * s, 0.55 * s)
      ..cubicTo(0.86 * s, 0.66 * s, 0.68 * s, 0.80 * s, 0.50 * s, 0.92 * s)
      ..cubicTo(0.32 * s, 0.80 * s, 0.14 * s, 0.66 * s, 0.09 * s, 0.55 * s)
      ..close();
    canvas.drawPath(mask, fill(cream));

    // Gözler
    for (final x in [0.35, 0.65]) {
      canvas.drawOval(
          Rect.fromCenter(
              center: p(x, 0.50), width: 0.085 * s, height: 0.11 * s),
          fill(ink));
      canvas.drawCircle(p(x + 0.015, 0.48), 0.018 * s, fill(Colors.white));
    }

    // Burun
    final nose = Path()
      ..moveTo(0.44 * s, 0.78 * s)
      ..quadraticBezierTo(0.50 * s, 0.75 * s, 0.56 * s, 0.78 * s)
      ..quadraticBezierTo(0.55 * s, 0.84 * s, 0.50 * s, 0.86 * s)
      ..quadraticBezierTo(0.45 * s, 0.84 * s, 0.44 * s, 0.78 * s)
      ..close();
    canvas.drawPath(nose, fill(ink));

    canvas.restore();
  }

  @override
  bool shouldRepaint(FoxPainter oldDelegate) => false;
}
