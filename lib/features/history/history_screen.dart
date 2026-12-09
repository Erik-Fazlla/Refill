import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/day_window.dart';
import '../../core/history.dart';
import '../../core/labels.dart';
import '../../ui/loader.dart';
import '../../ui/theme.dart';

class HistoryData {
  const HistoryData({
    required this.days,
    required this.goalMl,
    required this.streak,
    required this.bottleMl,
    this.totals = const {},
  });

  /// Oldest first; the last entry is today.
  final List<(DateTime, int)> days;
  final int goalMl;
  final int streak;
  final int bottleMl;

  /// Every day's total for the last year, keyed by [dayKey].
  final Map<int, int> totals;

  int get average => days.isEmpty ? 0 : (days.fold<int>(0, (sum, d) => sum + d.$2) / days.length).round();
}

Future<HistoryData?> loadHistory(AppServices services, int range) async {
  final s = await services.repo.loadSettings();
  if (s == null) return null;
  final today = logicalDayFor(DateTime.now(), s.wakeMinute);
  DateTime back(int n) => DateTime(today.year, today.month, today.day - n);
  final totals = await services.repo.dailyTotals(back(365), today);
  return HistoryData(
    days: [for (var i = range - 1; i >= 0; i--) (back(i), totals[dayKey(back(i))] ?? 0)],
    goalMl: s.goalMl,
    streak: goalStreak(totals, s.goalMl, today),
    bottleMl: s.bottleMl,
    totals: totals,
  );
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  var _range = 7;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      SegmentedButton<int>(
        segments: const [
          ButtonSegment(value: 7, label: Text('7 days')),
          ButtonSegment(value: 30, label: Text('30 days')),
        ],
        selected: {_range},
        onSelectionChanged: (v) => setState(() => _range = v.first),
      ),
      const SizedBox(height: 16),
      Loader<HistoryData?>(
        key: ValueKey(_range),
        load: (s) => loadHistory(s, _range),
        builder: (context, data) => data == null ? const SizedBox.shrink() : HistoryView(data: data),
      ),
    ],
  );
}

class HistoryView extends StatefulWidget {
  const HistoryView({super.key, required this.data});

  final HistoryData data;

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  /// Index into [HistoryData.days]; starts on today.
  late int _selected = widget.data.days.length - 1;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final c = context.colors;
    if (data.days.every((d) => d.$2 == 0)) {
      return Padding(
        padding: const EdgeInsets.only(top: 48),
        child: Column(
          children: [
            Icon(Icons.water_drop_outlined, size: 48, color: c.waterLine),
            const SizedBox(height: 12),
            Text('No water logged in this range yet.', style: TextStyle(color: c.ink)),
            const SizedBox(height: 4),
            Text('Answer a reminder or tap a quick-add on Today.', style: TextStyle(color: c.muted)),
          ],
        ),
      );
    }
    final (day, ml) = data.days[_selected];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _Stat(
                icon: Icons.local_fire_department_outlined,
                value: '${data.streak} day streak',
                label: 'Goal met in a row',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(icon: Icons.water_drop_outlined, value: 'Average ${data.average} ml', label: 'Per day'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
            child: IntakeChart(data: data, selected: _selected, onSelect: (i) => setState(() => _selected = i)),
          ),
        ),
        const SizedBox(height: 12),
        DayBottles(day: day, ml: ml, bottleMl: data.bottleMl, goalMl: data.goalMl),
        if (data.days.length > 7) ...[
          const SectionLabel('Last 5 weeks'),
          Heatmap(
            data: data,
            selectedDay: day,
            onSelect: (d) {
              final i = data.days.indexWhere((e) => dayKey(e.$1) == dayKey(d));
              if (i >= 0) setState(() => _selected = i);
            },
          ),
        ],
      ],
    );
  }
}

/// Bar chart of daily totals with a labelled goal line. Tap a bar to select
/// its day.
class IntakeChart extends StatelessWidget {
  const IntakeChart({super.key, required this.data, required this.selected, required this.onSelect});

  final HistoryData data;
  final int selected;
  final ValueChanged<int> onSelect;

  static const height = 180.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final peak = data.days.fold<int>(data.goalMl, (m, d) => d.$2 > m ? d.$2 : m);
    final top = peak * 1.15;
    final goalY = height * (1 - data.goalMl / top);
    final wide = data.days.length > 7;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Guide lines at the bottom and the goal.
              Positioned(left: 0, right: 0, bottom: 0, child: Container(height: 1, color: c.divider)),
              Positioned(
                left: 0,
                right: 0,
                top: goalY,
                child: CustomPaint(
                  painter: _DashPainter(c.accent.withValues(alpha: 0.7)),
                  size: const Size.fromHeight(1),
                ),
              ),
              Positioned(
                right: 0,
                top: goalY - 18,
                child: Text(
                  'Goal ${litres(data.goalMl)}',
                  style: TextStyle(color: c.accent, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < data.days.length; i++)
                    Expanded(
                      child: GestureDetector(
                        key: ValueKey('bar$i'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelect(i),
                        child: _Bar(
                          ml: data.days[i].$2,
                          goalMl: data.goalMl,
                          maxHeight: height,
                          top: top,
                          selected: i == selected,
                          wide: wide,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < data.days.length; i++)
              Expanded(
                child: Text(
                  _axisLabel(data.days[i].$1, i, data.days.length),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  softWrap: false,
                  style: TextStyle(
                    color: i == selected ? c.ink : c.muted,
                    fontSize: 11,
                    fontWeight: i == selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// Weekday letters for a week; for a month, the date every 5 days counting
  /// back from today.
  static String _axisLabel(DateTime day, int i, int count) {
    if (count <= 7) return const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1];
    return (count - 1 - i) % 5 == 0 ? '${day.day}' : '';
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.ml,
    required this.goalMl,
    required this.maxHeight,
    required this.top,
    required this.selected,
    required this.wide,
  });

  final int ml;
  final int goalMl;
  final double maxHeight;
  final double top;
  final bool selected;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final met = ml >= goalMl;
    final h = ml <= 0 ? 0.0 : (maxHeight * ml / top).clamp(4.0, maxHeight);
    final colors = met
        ? [c.accent, c.waterLine.withValues(alpha: 0.75)]
        : [c.water.withValues(alpha: 0.95), c.water.withValues(alpha: 0.45)];
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (selected && !wide && ml > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              litres(ml),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              style: TextStyle(color: c.ink, fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          height: h,
          margin: EdgeInsets.symmetric(horizontal: wide ? 1.5 : 7),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors),
            borderRadius: BorderRadius.vertical(top: Radius.circular(wide ? 3 : 8)),
            border: selected ? Border.all(color: c.ink.withValues(alpha: 0.9), width: 1.5) : null,
          ),
        ),
      ],
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    for (double x = 0; x < size.width; x += 7) {
      canvas.drawLine(Offset(x, 0), Offset(x + 4, 0), p);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// The selected day drawn as bottles: whole ones full, the last one partly.
class DayBottles extends StatelessWidget {
  const DayBottles({super.key, required this.day, required this.ml, required this.bottleMl, required this.goalMl});

  final DateTime day;
  final int ml;
  final int bottleMl;
  final int goalMl;

  static const maxShown = 16;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final b = bottlesFor(ml, bottleMl);
    final count = b.full + b.partial;
    final shownFull = b.full > maxShown ? maxShown : b.full;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    shortDayLabel(day),
                    style: TextStyle(color: c.ink, fontWeight: FontWeight.w600, fontSize: 15),
                  ),
                ),
                Text(
                  '$ml ml',
                  style: TextStyle(color: ml >= goalMl ? c.accent : c.ink, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              ml <= 0
                  ? 'Nothing logged this day'
                  : '${bottleCountLabel(count)} of $bottleMl ml${ml >= goalMl ? ' · goal met' : ''}',
              style: TextStyle(color: c.muted, fontSize: 13),
            ),
            if (ml > 0) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  for (var i = 0; i < shownFull; i++) const MiniBottle(fill: 1),
                  if (b.full > maxShown)
                    Text('+${b.full - maxShown}', style: TextStyle(color: c.muted))
                  else if (b.partial > 0)
                    MiniBottle(fill: b.partial),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A small bottle icon filled to [fill] (0–1).
class MiniBottle extends StatelessWidget {
  const MiniBottle({super.key, required this.fill});

  final double fill;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: fill >= 1 ? 'Full bottle' : '${(fill * 100).round()}% of a bottle',
    child: CustomPaint(
      size: const Size(22, 44),
      painter: _MiniBottlePainter(fill: fill, colors: context.colors),
    ),
  );
}

class _MiniBottlePainter extends CustomPainter {
  _MiniBottlePainter({required this.fill, required this.colors});

  final double fill;
  final RefillColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    const cap = 6.0;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, cap, size.width, size.height - cap),
      const Radius.circular(7),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(size.width * 0.3, 0, size.width * 0.4, cap - 1), const Radius.circular(2)),
      Paint()..color = colors.waterLine.withValues(alpha: 0.6),
    );
    canvas.save();
    canvas.clipRRect(body);
    canvas.drawRRect(body, Paint()..color = colors.waterLine.withValues(alpha: 0.08));
    final top = cap + (size.height - cap) * (1 - fill.clamp(0.0, 1.0));
    canvas.drawRect(
      Rect.fromLTRB(0, top, size.width, size.height),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [colors.accent, colors.water],
        ).createShader(Rect.fromLTRB(0, top, size.width, size.height)),
    );
    canvas.restore();
    canvas.drawRRect(
      body,
      Paint()
        ..color = colors.waterLine.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_MiniBottlePainter old) => old.fill != fill || old.colors != colors;
}

/// Calendar heatmap of the last 30 days, Monday to Sunday per row.
class Heatmap extends StatelessWidget {
  const Heatmap({super.key, required this.data, required this.selectedDay, required this.onSelect});

  final HistoryData data;
  final DateTime selectedDay;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final first = data.days.first.$1;
    final last = data.days.last.$1;
    final start = heatmapStart(last, data.days.length);
    final weeks = ((last.difference(start).inDays + 1) / 7).ceil();
    final byKey = {for (final (d, ml) in data.days) dayKey(d): ml};
    Color shade(int level) => switch (level) {
      0 => c.chip.withValues(alpha: 0.6),
      1 => c.water.withValues(alpha: 0.3),
      2 => c.water.withValues(alpha: 0.55),
      3 => c.water.withValues(alpha: 0.85),
      _ => c.accent,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                for (final l in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                  Expanded(
                    child: Text(
                      l,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: c.muted, fontSize: 11),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            for (var w = 0; w < weeks; w++)
              Row(
                children: [
                  for (var d = 0; d < 7; d++)
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          final day = DateTime(start.year, start.month, start.day + w * 7 + d);
                          final inRange = !day.isBefore(first) && !day.isAfter(last);
                          final selected = dayKey(day) == dayKey(selectedDay);
                          final ml = byKey[dayKey(day)] ?? 0;
                          return Padding(
                            padding: const EdgeInsets.all(3),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: !inRange
                                  ? const SizedBox.shrink()
                                  : GestureDetector(
                                      key: ValueKey('heat${dayKey(day)}'),
                                      onTap: () => onSelect(day),
                                      child: Container(
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: shade(heatLevel(ml, data.goalMl)),
                                          borderRadius: BorderRadius.circular(8),
                                          border: selected ? Border.all(color: c.ink, width: 1.5) : null,
                                        ),
                                        child: Text(
                                          '${day.day}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: heatLevel(ml, data.goalMl) == 4
                                                ? Theme.of(context).colorScheme.onPrimary
                                                : c.ink.withValues(alpha: 0.8),
                                          ),
                                        ),
                                      ),
                                    ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('Less', style: TextStyle(color: c.muted, fontSize: 11)),
                for (var l = 0; l <= 4; l++)
                  Container(
                    width: 12,
                    height: 12,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(color: shade(l), borderRadius: BorderRadius.circular(3)),
                  ),
                Text('Goal', style: TextStyle(color: c.muted, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: c.accent, size: 22),
            const SizedBox(height: 10),
            Text(
              value,
              style: TextStyle(color: c.ink, fontWeight: FontWeight.w600, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: c.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
