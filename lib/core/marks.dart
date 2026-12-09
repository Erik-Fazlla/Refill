import 'day_window.dart';
import 'models.dart';

/// One time mark on a bottle: the level (1 full … 0 empty) and when the
/// water should be down to it on a steady pace.
class BottleMark {
  const BottleMark(this.level, this.at);

  final double level;
  final DateTime at;
}

/// The marks for one bottle of the day, in drinking order (full first).
class BottleFill {
  const BottleFill(this.number, this.marks);

  /// 1 for the first bottle of the day.
  final int number;
  final List<BottleMark> marks;
}

const markLevels = [1.0, 0.75, 0.5, 0.25, 0.0];

/// Time marks for every bottle of [logicalDay]: the ideal pace (0 ml at
/// reminder start, the goal at reminder end) split into bottles of
/// [RefillSettings.bottleMl]. The last bottle ends with a mark at the goal.
List<BottleFill> bottleMarks(RefillSettings s, DateTime logicalDay) {
  final w = DayWindow(logicalDay: logicalDay, wakeMinute: s.wakeMinute, sleepMinute: s.sleepMinute);
  final span = w.reminderEnd.difference(w.reminderStart).inSeconds;
  if (s.goalMl <= 0 || s.bottleMl <= 0 || span <= 0) return const [];
  DateTime timeFor(double totalMl) => w.reminderStart.add(Duration(seconds: (span * totalMl / s.goalMl).round()));

  final fills = <BottleFill>[];
  for (var i = 0; i * s.bottleMl < s.goalMl; i++) {
    final startMl = i * s.bottleMl;
    final marks = <BottleMark>[];
    for (final level in markLevels) {
      final total = startMl + (1 - level) * s.bottleMl;
      if (total > s.goalMl + 0.5) break;
      marks.add(BottleMark(level, timeFor(total)));
    }
    final endLevel = 1 - (s.goalMl - startMl) / s.bottleMl;
    if (endLevel > 0.001 && !markLevels.any((l) => (l - endLevel).abs() < 0.001)) {
      marks.add(BottleMark(endLevel, timeFor(s.goalMl.toDouble())));
    }
    fills.add(BottleFill(i + 1, marks));
  }
  return fills;
}
