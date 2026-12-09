import 'day_window.dart';

/// Consecutive logical days at or above [goalMl], ending today (or yesterday
/// if today's goal isn't reached yet). [totals] is keyed by [dayKey].
int goalStreak(Map<int, int> totals, int goalMl, DateTime today) {
  var day = today;
  if ((totals[dayKey(day)] ?? 0) < goalMl) day = DateTime(day.year, day.month, day.day - 1);
  var streak = 0;
  while ((totals[dayKey(day)] ?? 0) >= goalMl) {
    streak++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return streak;
}

/// How [ml] looks in bottles of [bottleMl]: whole bottles, plus the fill
/// (0–1) of one more partly drunk bottle (0 when it divides evenly).
({int full, double partial}) bottlesFor(int ml, int bottleMl) {
  if (ml <= 0 || bottleMl <= 0) return (full: 0, partial: 0);
  final full = ml ~/ bottleMl;
  return (full: full, partial: (ml - full * bottleMl) / bottleMl);
}

/// Heatmap shade for a day: 0 nothing, 1–3 part of the goal, 4 goal met.
int heatLevel(int ml, int goalMl) {
  if (ml <= 0) return 0;
  if (ml >= goalMl) return 4;
  final ratio = ml / goalMl;
  return ratio < 1 / 3 ? 1 : (ratio < 2 / 3 ? 2 : 3);
}

/// Monday that starts the heatmap so it ends with the week holding [lastDay]
/// and covers [days] days.
DateTime heatmapStart(DateTime lastDay, int days) {
  final first = DateTime(lastDay.year, lastDay.month, lastDay.day - (days - 1));
  return DateTime(first.year, first.month, first.day - (first.weekday - 1));
}
