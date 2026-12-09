import 'planner.dart';

String hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String minuteLabel(int minuteOfDay) => hhmm(DateTime(2000, 1, 1, 0, minuteOfDay));

String levelLabel(double level) {
  if (level < 0.01) return 'empty';
  if (level > 0.99) return 'full';
  for (final (value, label) in const [(0.25, '¼'), (0.5, '½'), (0.75, '¾')]) {
    if ((level - value).abs() < 0.01) return label;
  }
  return '${(level * 100).round()}%';
}

String checkpointTitle(Checkpoint c) =>
    c.targetLevel < 0.01 ? 'Finish your bottle' : 'Drink down to ${levelLabel(c.targetLevel)}';

String paceText(Plan plan, int goalMl) {
  final litres = (plan.projectedTotalMl / 1000).toStringAsFixed(1);
  if (plan.goalReached) return 'Goal reached';
  if (plan.checkpoints.isEmpty) return '$litres L today';
  if (plan.projectedTotalMl >= goalMl) return 'On track';
  return 'On track for $litres L';
}

const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

String weekdayName(DateTime d) => _days[d.weekday - 1];

String weekdaysLabel(Set<int> days) {
  if (days.length == 7) return 'Every day';
  if (days.length == 5 && days.containsAll(const {1, 2, 3, 4, 5})) return 'Weekdays';
  final sorted = days.toList()..sort();
  return [for (final d in sorted) _days[d - 1].substring(0, 3)].join(', ');
}

/// A common guide: about 33 ml per kg of body weight, rounded to 50 ml.
int suggestGoalMl(int weightKg) => (weightKg * 33 / 50).round() * 50;

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "9 Dec 2026".
String shortDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// "Wed 9 Dec".
String shortDayLabel(DateTime d) => '${_days[d.weekday - 1].substring(0, 3)} ${d.day} ${_months[d.month - 1]}';

/// "2.3 L", "3 L".
String litres(int ml) {
  final l = ml / 1000;
  final text = l.toStringAsFixed(1);
  return '${text.endsWith('.0') ? text.substring(0, text.length - 2) : text} L';
}

/// "1 bottle", "3.5 bottles", "2.3 bottles".
String bottleCountLabel(double count) {
  final rounded = (count * 10).round() / 10;
  final text = rounded == rounded.roundToDouble() ? '${rounded.round()}' : rounded.toStringAsFixed(1);
  return '$text ${rounded == 1 ? 'bottle' : 'bottles'}';
}
