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
