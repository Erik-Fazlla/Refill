import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../core/labels.dart';
import '../core/marks.dart';

/// Print resolution: 300 dots per inch.
const dotsPerCm = 300 / 2.54;

/// Renders printable time-mark strips, one per bottle, side by side. The
/// water column of each strip is [heightCm] tall at 300 dpi, so printed at
/// 100 % it matches the real bottle.
Future<Uint8List> renderMarksStrip({
  required List<BottleFill> fills,
  required int heightCm,
  required String title,
}) async {
  const stripW = 3.2 * dotsPerCm;
  const gap = 0.6 * dotsPerCm;
  const margin = 0.8 * dotsPerCm;
  const header = 1.6 * dotsPerCm;
  final columnH = heightCm * dotsPerCm;
  final width = margin * 2 + fills.length * stripW + (fills.length - 1).clamp(0, 99) * gap;
  final height = margin * 2 + header + columnH;

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(Rect.fromLTWH(0, 0, width, height), Paint()..color = const Color(0xFFFFFFFF));
  const ink = Color(0xFF0A1F4D);

  void text(String s, Offset at, {double size = 40, FontWeight weight = FontWeight.w400, bool right = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(color: ink, fontSize: size, fontWeight: weight),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, right ? at - Offset(tp.width, tp.height / 2) : at - Offset(0, tp.height / 2));
  }

  text(title, const Offset(margin, margin + 30), size: 46, weight: FontWeight.w600);
  text(
    'Print at 100 %, cut out, tape to the bottle with the top line at the water line.',
    const Offset(margin, margin + 95),
    size: 30,
  );

  final line = Paint()
    ..color = ink
    ..strokeWidth = 4;
  final thin = Paint()
    ..color = ink
    ..strokeWidth = 2;
  for (var i = 0; i < fills.length; i++) {
    final left = margin + i * (stripW + gap);
    const top = margin + header;
    canvas.drawRect(
      Rect.fromLTWH(left, top, stripW, columnH),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    text('Bottle ${fills[i].number}', Offset(left + 20, top - 40), size: 34, weight: FontWeight.w600);
    for (final m in fills[i].marks) {
      final y = top + (1 - m.level) * columnH;
      canvas.drawLine(Offset(left, y), Offset(left + stripW * 0.35, y), m.level == 1 || m.level == 0 ? line : thin);
      final labelY = (y + (m.level == 1 ? 28 : (m.level == 0 ? -28 : 0))).toDouble();
      text(hhmm(m.at), Offset(left + stripW - 20, labelY), size: 44, weight: FontWeight.w600, right: true);
    }
  }

  final image = await recorder.endRecording().toImage(width.ceil(), height.ceil());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return withPrintDpi(bytes!.buffer.asUint8List());
}

/// Adds a pHYs chunk saying 300 dpi, so photo apps and printers keep the
/// real size instead of stretching the strip to the page.
Uint8List withPrintDpi(Uint8List png) {
  const ihdrEnd = 8 + 4 + 4 + 13 + 4; // signature, length, type, IHDR data, CRC
  final perMetre = (dotsPerCm * 100).round();
  final body = BytesBuilder()
    ..add('pHYs'.codeUnits)
    ..add(_u32(perMetre))
    ..add(_u32(perMetre))
    ..addByte(1); // unit: metre
  final chunk = body.toBytes();
  return (BytesBuilder()
        ..add(png.sublist(0, ihdrEnd))
        ..add(_u32(chunk.length - 4))
        ..add(chunk)
        ..add(_u32(_crc32(chunk)))
        ..add(png.sublist(ihdrEnd)))
      .toBytes();
}

List<int> _u32(int v) => [(v >> 24) & 0xFF, (v >> 16) & 0xFF, (v >> 8) & 0xFF, v & 0xFF];

int _crc32(List<int> data) {
  var crc = 0xFFFFFFFF;
  for (final b in data) {
    crc ^= b;
    for (var k = 0; k < 8; k++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xEDB88320 : crc >> 1;
    }
  }
  return crc ^ 0xFFFFFFFF;
}
