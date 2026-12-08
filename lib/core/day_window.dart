/// The logical day an instant belongs to: the calendar date, or the previous
/// date if the instant is before wake time.
DateTime logicalDayFor(DateTime at, int wakeMinute) {
  final minutes = at.hour * 60 + at.minute;
  final shift = minutes < wakeMinute ? 1 : 0;
  return DateTime(at.year, at.month, at.day - shift);
}

/// Timezone-independent storage key for a logical day, e.g. 20261208.
int dayKey(DateTime logicalDay) =>
    logicalDay.year * 10000 + logicalDay.month * 100 + logicalDay.day;

DateTime dayFromKey(int key) => DateTime(key ~/ 10000, key ~/ 100 % 100, key % 100);

/// Key instants of one logical day.
class DayWindow {
  DayWindow({required this.logicalDay, required this.wakeMinute, required this.sleepMinute});

  final DateTime logicalDay;
  final int wakeMinute;
  final int sleepMinute;

  int get _sleep => sleepMinute <= wakeMinute ? sleepMinute + 1440 : sleepMinute;

  /// Local instant [minute] minutes after the logical day's midnight (may exceed 1440).
  DateTime at(int minute) =>
      DateTime(logicalDay.year, logicalDay.month, logicalDay.day, 0, minute);

  DateTime get reminderStart => at(wakeMinute + 30);
  DateTime get reminderEnd => at(_sleep - 60);
  DateTime get dayEndCheck => at(_sleep - 30);
}
