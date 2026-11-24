// Uygulama ikonunu PlatePainter çiziminden üretir.
// Çalıştırma:  flutter test tool/export_icon_test.dart
// Ardından:    dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seri_takip/plate_logo.dart';

const iconBackground = Color(0xFF15212A);

Future<void> _render(String path, {Color? bg, required double scale}) async {
  const n = 1024.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (bg != null) {
    canvas.drawRect(const Rect.fromLTWH(0, 0, n, n), Paint()..color = bg);
  }
  final fox = n * scale;
  canvas.translate((n - fox) / 2, (n - fox) / 2);
  const PlatePainter().paint(canvas, Size(fox, fox));
  final image = await recorder.endRecording().toImage(n.toInt(), n.toInt());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  testWidgets('ikon PNG dosyalarını üret', (tester) async {
    await tester.runAsync(() async {
      // Eski Android sürümleri için arka planlı tam ikon.
      await _render('assets/icon/icon.png', bg: iconBackground, scale: 0.80);
      // Uyarlanabilir ikon ön planı; üreteç %16 iç boşluk ekler.
      await _render('assets/icon/icon_foreground.png', scale: 0.86);
    });
    expect(File('assets/icon/icon.png').existsSync(), isTrue);
  });
}
