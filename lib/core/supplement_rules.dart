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
///
/// Times are compared within the user's day, which starts at [wakeMinute]:
/// with wake at 07:00, 01:00 comes after 23:00.
SpacingConflict? spacingConflict(SupplementSpec s, Iterable<SupplementSpec> all, {int wakeMinute = 0}) {
  int inDay(int m) => m < wakeMinute ? m + 24 * 60 : m;
  final end = wakeMinute + 24 * 60;
  for (final o in all) {
    if (o.id == s.id) continue;
    final hours = s.apartFrom == o.id
        ? s.apartHours
        : o.apartFrom == s.id
        ? o.apartHours
        : null;
    if (hours == null || s.weekdays.intersection(o.weekdays).isEmpty) continue;
    final gap = hours * 60;
    final mine = inDay(s.minuteOfDay);
    final theirs = inDay(o.minuteOfDay);
    if ((mine - theirs).abs() >= gap) continue;
    final later = theirs + gap;
    final earlier = theirs - gap;
    final fitsLater = later < end;
    final fitsEarlier = earlier >= wakeMinute;
    final pick = mine >= theirs
        ? (fitsLater ? later : (fitsEarlier ? earlier : null))
        : (fitsEarlier ? earlier : (fitsLater ? later : null));
    return SpacingConflict(other: o, hours: hours, suggestedMinute: pick == null ? null : pick % (24 * 60));
  }
  return null;
}
