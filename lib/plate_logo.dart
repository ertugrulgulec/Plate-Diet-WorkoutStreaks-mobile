import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Uygulama logosu: sol yarısı ağırlık plakası (antrenman),
/// sağ yarısı yemek tabağı (diyet). Uygulama ikonu bu çizimden üretilir
/// (tool/export_icon_test.dart). Ortadaki delik ve iki yarıyı ayıran
/// boşluk gerçekten şeffaf kesilir; her zeminde çalışır.
class PlateLogo extends StatelessWidget {
  const PlateLogo({super.key, this.size = 40});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: const CustomPaint(painter: PlatePainter()),
      );
}

class PlatePainter extends CustomPainter {
  const PlatePainter();

  // Ağırlık plakası
  static const rubber = Color(0xFF23292E);
  static const rubberRim = Color(0xFF4A545B);
  static const band = Color(0xFF58CC02); // uygulamanın yeşili
  static const steel = Color(0xFFCAD3D9);
  static const steelDark = Color(0xFF8E9AA2);

  // Yemek tabağı
  static const china = Color(0xFFF3F5F6);
  static const chinaRim = Color(0xFFDCE2E6);
  static const chinaWell = Color(0xFFFCFDFD);
  static const leaf = Color(0xFF58CC02);
  static const leafDark = Color(0xFF3F9400);
  static const tomato = Color(0xFFFF5A4E);
  static const egg = Color(0xFFFFC800);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - s) / 2, (size.height - s) / 2);
    Offset p(double x, double y) => Offset(x * s, y * s);
    Paint fill(Color c) => Paint()
      ..color = c
      ..isAntiAlias = true;
    final c = p(0.5, 0.5);
    final full = Offset.zero & Size(s, s);

    canvas.saveLayer(full, Paint());

    // ---- Sol yarı: ağırlık plakası
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, 0.5 * s, s));
    canvas.drawCircle(c, 0.44 * s, fill(rubberRim));
    canvas.drawCircle(c, 0.405 * s, fill(rubber));
    // yükseltilmiş iç halka
    canvas.drawCircle(
        c,
        0.345 * s,
        Paint()
          ..color = rubberRim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.02 * s);
    // renkli yarışma bandı
    canvas.drawCircle(
        c,
        0.29 * s,
        Paint()
          ..color = band
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.05 * s);
    // çelik göbek
    canvas.drawCircle(c, 0.15 * s, fill(steelDark));
    canvas.drawCircle(c, 0.13 * s, fill(steel));
    canvas.restore();

    // ---- Sağ yarı: yemek tabağı
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0.5 * s, 0, s, s));
    canvas.drawCircle(c, 0.44 * s, fill(chinaRim));
    canvas.drawCircle(c, 0.425 * s, fill(china));
    canvas.drawCircle(c, 0.30 * s, fill(chinaRim));
    canvas.drawCircle(c, 0.285 * s, fill(chinaWell));

    // Tabaktaki yemek: yaprak, domates ve yumurta sarısı
    _leaf(canvas, p(0.66, 0.38), 0.17 * s, -0.6);
    _leaf(canvas, p(0.73, 0.50), 0.13 * s, 0.5);
    canvas.drawCircle(p(0.64, 0.62), 0.055 * s, fill(tomato));
    canvas.drawCircle(p(0.625, 0.605), 0.015 * s,
        fill(Colors.white.withValues(alpha: 0.55)));
    canvas.drawCircle(p(0.755, 0.655), 0.035 * s, fill(egg));
    canvas.restore();

    // ---- Kesimler: göbek deliği ve iki yarı arasındaki boşluk
    final clear = Paint()..blendMode = BlendMode.clear;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, 0.5 * s, s)); // delik yalnızca plakada
    canvas.drawCircle(c, 0.075 * s, clear);
    canvas.restore();
    canvas.drawRect(
        Rect.fromCenter(center: c, width: 0.022 * s, height: 0.9 * s), clear);
    canvas.restore(); // saveLayer

    canvas.restore();
  }

  void _leaf(Canvas canvas, Offset center, double len, double angle) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final w = len * 0.42;
    final path = Path()
      ..moveTo(-len / 2, 0)
      ..quadraticBezierTo(0, -w, len / 2, 0)
      ..quadraticBezierTo(0, w, -len / 2, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = leaf);
    canvas.drawLine(
        Offset(-len * 0.42, 0),
        Offset(len * 0.42, 0),
        Paint()
          ..color = leafDark
          ..strokeWidth = math.max(1, len * 0.06)
          ..strokeCap = StrokeCap.round);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PlatePainter oldDelegate) => false;
}
