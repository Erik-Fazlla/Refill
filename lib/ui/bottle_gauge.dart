import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/labels.dart';
import 'theme.dart';

/// The hero of the Today screen: a bottle filled to [level], with a dashed
/// line at the next checkpoint's [targetLevel].
class BottleGauge extends StatelessWidget {
  const BottleGauge({
    super.key,
    required this.level,
    this.targetLevel,
    this.width = 88,
    this.height = 240,
  });

  final double level;
  final double? targetLevel;
  final double width;
  final double height;

  static const capHeight = 16.0;

  /// Distance from the widget's top to the line for [level], so labels beside
  /// the bottle can line up with it.
  static double lineY(double level, double height) =>
      capHeight + (height - capHeight) * (1 - level.clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Bottle ${levelLabel(level)} full',
        // The water eases to its new level after every answer.
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: level),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, shown, _) => CustomPaint(
            size: Size(width, height),
            painter: _BottlePainter(level: shown, target: targetLevel, colors: context.colors),
          ),
        ),
      );
}

class _BottlePainter extends CustomPainter {
  _BottlePainter({required this.level, required this.target, required this.colors});

  final double level;
  final double? target;
  final RefillColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = colors.waterLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final capWidth = size.width * 0.36;
    final cap = RRect.fromRectAndCorners(
      Rect.fromLTWH((size.width - capWidth) / 2, 0, capWidth, BottleGauge.capHeight),
      topLeft: const Radius.circular(4),
      topRight: const Radius.circular(4),
    );
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, BottleGauge.capHeight, size.width, size.height - BottleGauge.capHeight),
      const Radius.circular(18),
    );

    canvas.save();
    canvas.clipRRect(body);
    canvas.drawRect(
      Rect.fromLTRB(0, BottleGauge.lineY(level, size.height), size.width, size.height),
      Paint()..color = colors.water,
    );
    canvas.restore();

    final t = target;
    if (t != null) {
      final y = BottleGauge.lineY(t, size.height);
      final dash = Paint()
        ..color = colors.onChip
        ..strokeWidth = 1.5;
      for (double x = 4; x < size.width - 4; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, size.width - 4), y), dash);
      }
    }
    canvas.drawRRect(body, stroke);
    canvas.drawRRect(cap, stroke);
  }

  @override
  bool shouldRepaint(_BottlePainter old) =>
      old.level != level || old.target != target || old.colors != colors;
}
