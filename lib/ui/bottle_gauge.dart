import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/labels.dart';
import 'theme.dart';

/// The hero of the Today screen: a glass bottle filled to [level], with a
/// dashed line at the next checkpoint's [targetLevel].
class BottleGauge extends StatelessWidget {
  const BottleGauge({super.key, required this.level, this.targetLevel, this.width = 88, this.height = 240});

  final double level;
  final double? targetLevel;
  final double width;
  final double height;

  static const capHeight = 18.0;

  /// Distance from the widget's top to the line for [level], so labels beside
  /// the bottle can line up with it.
  static double lineY(double level, double height) => capHeight + (height - capHeight) * (1 - level.clamp(0.0, 1.0));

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
        painter: _BottlePainter(
          level: shown,
          target: targetLevel,
          colors: context.colors,
          dark: Theme.of(context).brightness == Brightness.dark,
        ),
      ),
    ),
  );
}

class _BottlePainter extends CustomPainter {
  _BottlePainter({required this.level, required this.target, required this.colors, required this.dark});

  final double level;
  final double? target;
  final RefillColors colors;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final capWidth = size.width * 0.38;
    final cap = RRect.fromRectAndCorners(
      Rect.fromLTWH((size.width - capWidth) / 2, 0, capWidth, BottleGauge.capHeight - 3),
      topLeft: const Radius.circular(6),
      topRight: const Radius.circular(6),
      bottomLeft: const Radius.circular(2),
      bottomRight: const Radius.circular(2),
    );
    final bodyRect = Rect.fromLTWH(0, BottleGauge.capHeight, size.width, size.height - BottleGauge.capHeight);
    final body = RRect.fromRectAndRadius(bodyRect, const Radius.circular(26));

    // Soft glow behind the glass.
    canvas.drawRRect(
      body,
      Paint()
        ..color = colors.waterLine.withValues(alpha: dark ? 0.22 : 0.12)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );

    canvas.save();
    canvas.clipRRect(body);
    // Empty glass.
    canvas.drawRect(bodyRect, Paint()..color = colors.waterLine.withValues(alpha: dark ? 0.07 : 0.06));

    // Water with a gentle wave on top.
    final top = BottleGauge.lineY(level, size.height);
    if (level > 0.001) {
      const amp = 3.5;
      final wave = Path()..moveTo(0, top);
      for (double x = 0; x <= size.width; x += 2) {
        wave.lineTo(x, top + math.sin(x / size.width * 2 * math.pi) * amp);
      }
      wave
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(
        wave,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark ? const [Brand.cyan, Brand.deepWater] : [colors.water, colors.waterLine],
          ).createShader(Rect.fromLTRB(0, top, size.width, size.height)),
      );
      // Bright surface line.
      final surface = Path()..moveTo(0, top);
      for (double x = 0; x <= size.width; x += 2) {
        surface.lineTo(x, top + math.sin(x / size.width * 2 * math.pi) * amp);
      }
      canvas.drawPath(
        surface,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    // Glass highlight down the left side.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.12, BottleGauge.capHeight + 18, size.width * 0.08, bodyRect.height - 44),
        const Radius.circular(8),
      ),
      Paint()..color = Colors.white.withValues(alpha: dark ? 0.16 : 0.35),
    );
    canvas.restore();

    final t = target;
    if (t != null) {
      // Keep the line inside the glass at both ends.
      final y = BottleGauge.lineY(t, size.height).clamp(BottleGauge.capHeight + 8, size.height - 8);
      final dash = Paint()
        ..color = dark ? Colors.white.withValues(alpha: 0.9) : colors.onChip
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      for (double x = 8; x < size.width - 8; x += 9) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, size.width - 8), y), dash);
      }
    }

    final stroke = Paint()
      ..color = colors.waterLine.withValues(alpha: dark ? 0.7 : 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(body, stroke);
    canvas.drawRRect(cap, Paint()..color = colors.waterLine.withValues(alpha: dark ? 0.55 : 0.4));
  }

  @override
  bool shouldRepaint(_BottlePainter old) =>
      old.level != level || old.target != target || old.colors != colors || old.dark != dark;
}
