import 'models.dart';

/// Short label for when to take it, or null for "any time".
String? timingLabel(SupplementTiming t) => switch (t) {
  SupplementTiming.any => null,
  SupplementTiming.withFood => 'with food',
  SupplementTiming.emptyStomach => 'on an empty stomach',
};

/// A "keep apart" rule that the current times break.
class SpacingConflict {
  const SpacingConflict({required this.other, required this.hours, required this.suggestedMinute});

  /// The supplement it is too close to.
  final SupplementSpec other;
  final int hours;

  /// A time for the supplement that keeps the gap, or null if none fits
  /// in the day.
  final int? suggestedMinute;
}

/// Whether [s] is too close to a supplement it must be kept apart from
/// (its own rule, or another's rule naming it). Only counts when both are
/// taken on a shared weekday.
SpacingConflict? spacingConflict(SupplementSpec s, Iterable<SupplementSpec> all) {
  for (final o in all) {
    if (o.id == s.id) continue;
    final hours = s.apartFrom == o.id
        ? s.apartHours
        : o.apartFrom == s.id
        ? o.apartHours
        : null;
    if (hours == null || s.weekdays.intersection(o.weekdays).isEmpty) continue;
    final gap = hours * 60;
    if ((s.minuteOfDay - o.minuteOfDay).abs() >= gap) continue;
    final later = o.minuteOfDay + gap;
    final earlier = o.minuteOfDay - gap;
    final suggested = s.minuteOfDay >= o.minuteOfDay
        ? (later < 24 * 60 ? later : (earlier >= 0 ? earlier : null))
        : (earlier >= 0 ? earlier : (later < 24 * 60 ? later : null));
    return SpacingConflict(other: o, hours: hours, suggestedMinute: suggested);
  }
  return null;
}
