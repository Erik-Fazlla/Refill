import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/day_window.dart';
import '../../core/labels.dart';
import '../../core/marks.dart';
import '../../core/models.dart';
import '../../ui/dialogs.dart';
import '../../ui/loader.dart';
import '../../ui/marks_strip.dart';
import '../../ui/theme.dart';

Future<void> openTimeMarks(BuildContext context) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TimeMarksScreen()));

/// Where the water should be in each bottle, and when, on a steady day.
class TimeMarksScreen extends StatelessWidget {
  const TimeMarksScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Time marks'), backgroundColor: Colors.transparent),
    body: Loader<RefillSettings?>(
      load: (s) => s.repo.loadSettings(),
      builder: (context, s) => s == null ? const SizedBox.shrink() : _MarksView(settings: s),
    ),
  );
}

class _MarksView extends StatelessWidget {
  const _MarksView({required this.settings});

  final RefillSettings settings;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = DateTime.now();
    final day = logicalDayFor(now, settings.wakeMinute);
    final fills = bottleMarks(settings, day);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Text(
          '${litres(settings.goalMl)} in ${settings.bottleMl} ml bottles, on a steady pace. '
          'Drink so the water is down to each line by its time.',
          style: TextStyle(color: c.muted, height: 1.4),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 330,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: fills.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) => Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bottle ${fills[i].number}',
                      style: TextStyle(color: c.ink, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    CustomPaint(
                      size: const Size(150, 270),
                      painter: _MarkedBottlePainter(fill: fills[i], now: now, colors: c),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          key: const Key('printMarks'),
          onPressed: fills.isEmpty ? null : () => _print(context, fills),
          icon: const Icon(Icons.print_outlined),
          label: const Text('Print marks'),
        ),
        const SizedBox(height: 8),
        Text(
          'Makes a picture of strips at your bottle\'s real height. Print it at 100 % and tape it on.',
          style: TextStyle(color: c.muted, fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Future<void> _print(BuildContext context, List<BottleFill> fills) async {
    final services = AppScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final cm = await askNumber(
      context,
      title: 'Water height of your bottle',
      suffix: 'cm',
      initial: settings.markHeightCm,
      min: 5,
      max: 40,
    );
    if (cm == null) return;
    try {
      await services.repo.saveSettings(settings.copyWith(markHeightCm: cm));
      final png = await renderMarksStrip(
        fills: fills,
        heightCm: cm,
        title: 'Refill · ${settings.bottleMl} ml bottle · ${litres(settings.goalMl)} a day',
      );
      await services.platform.shareImage('refill-time-marks.png', png);
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Could not make the marks. Try again.')));
    }
  }
}

class _MarkedBottlePainter extends CustomPainter {
  _MarkedBottlePainter({required this.fill, required this.now, required this.colors});

  final BottleFill fill;
  final DateTime now;
  final RefillColors colors;

  static const bottleW = 62.0;
  static const cap = 14.0;

  @override
  void paint(Canvas canvas, Size size) {
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(0, cap, bottleW, size.height - cap), const Radius.circular(18));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(bottleW * 0.3, 0, bottleW * 0.4, cap - 3), const Radius.circular(4)),
      Paint()..color = colors.waterLine.withValues(alpha: 0.5),
    );
    canvas.drawRRect(body, Paint()..color = colors.waterLine.withValues(alpha: 0.08));
    canvas.drawRRect(
      body,
      Paint()
        ..color = colors.waterLine.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final inner = size.height - cap - 16;
    for (final m in fill.marks) {
      final y = cap + 8 + (1 - m.level) * inner;
      final past = m.at.isBefore(now);
      final color = past ? colors.muted.withValues(alpha: 0.6) : colors.accent;
      canvas.drawLine(
        Offset(bottleW - 20, y),
        Offset(bottleW + 10, y),
        Paint()
          ..color = color
          ..strokeWidth = 2,
      );
      final tp = TextPainter(
        text: TextSpan(
          children: [
            TextSpan(
              text: hhmm(m.at),
              style: TextStyle(color: past ? colors.muted : colors.ink, fontSize: 14, fontWeight: FontWeight.w600),
            ),
            TextSpan(
              text: '  ${levelLabel(m.level)}',
              style: TextStyle(color: colors.muted, fontSize: 11),
            ),
          ],
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(bottleW + 16, y - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_MarkedBottlePainter old) => old.fill != fill || old.colors != colors || old.now != now;
}
