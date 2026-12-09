import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/day_window.dart';
import '../../core/history.dart';
import '../../ui/loader.dart';
import '../../ui/theme.dart';

class HistoryData {
  const HistoryData({required this.days, required this.goalMl, required this.streak});

  final List<(DateTime, int)> days;
  final int goalMl;
  final int streak;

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
        builder: (context, data) => data == null ? const SizedBox.shrink() : _HistoryView(data: data),
      ),
    ],
  );
}

class _HistoryView extends StatelessWidget {
  const _HistoryView({required this.data});

  final HistoryData data;
  static const _chartHeight = 160.0;
  static const _scale = 1.25; // bars can go 25% over the goal line

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final goalY = _chartHeight / _scale;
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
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
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Goal ${data.goalMl} ml', style: TextStyle(color: c.muted, fontSize: 12)),
                const SizedBox(height: 12),
                SizedBox(
                  height: _chartHeight,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: goalY,
                        child: Container(height: 1.5, color: c.accent.withValues(alpha: 0.6)),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final (_, ml) in data.days)
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.symmetric(horizontal: data.days.length > 7 ? 1.5 : 7),
                                child: Container(
                                  height: (ml / data.goalMl).clamp(0.0, _scale) / _scale * _chartHeight,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: ml >= data.goalMl
                                          ? [c.accent, c.waterLine.withValues(alpha: 0.7)]
                                          : [c.water.withValues(alpha: 0.8), c.water.withValues(alpha: 0.35)],
                                    ),
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(data.days.length > 7 ? 3 : 8),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (data.days.length <= 7) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final (day, _) in data.days)
                        Expanded(
                          child: Text(
                            const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1],
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.muted, fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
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
