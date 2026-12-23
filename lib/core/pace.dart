import 'day_window.dart';
import 'models.dart';
import 'planner.dart';

/// What the user "should" have drunk by [t] on a steady pace: 0 at
/// reminder start, the goal at reminder end.
int idealTotalAt(RefillSettings s, DateTime logicalDay, DateTime t) {
  final w = DayWindow(logicalDay: logicalDay, wakeMinute: s.wakeMinute, sleepMinute: s.sleepMinute);
  final span = w.reminderEnd.difference(w.reminderStart).inSeconds;
  if (span <= 0) return s.goalMl;
  final done = t.difference(w.reminderStart).inSeconds / span;
  return (s.goalMl * done.clamp(0.0, 1.0)).round();
}

/// [allowed] evenly spread picks out of [count] items, always including the
/// last one (the "finish your bottle" reminder).
List<int> pickSpread(int count, int allowed) {
  if (allowed >= count) return [for (var i = 0; i < count; i++) i];
  if (allowed <= 0) return const [];
  return [for (var k = 1; k <= allowed; k++) (k * count / allowed).round() - 1];
}

/// Indexes of [plan]'s checkpoints that get a notification.
///
/// Quiet mode (today only) silences checkpoints the user is already past on
/// the ideal pace. The daily budget then keeps an even spread of the rest;
/// [shownToday] reminders already used part of today's budget, [shownBeforePlan]
/// of them before the plan's anchor.
Set<int> notifyingCheckpoints({
  required Plan plan,
  required RefillSettings settings,
  required bool isToday,
  int consumedMl = 0,
  int shownToday = 0,
  int shownBeforePlan = 0,
}) {
  // Missed checkpoints stay in the count (as negative indexes), so the same
  // reminders are picked however often the day is replanned.
  final skipped = plan.missed.length;
  final all = [...plan.missed, ...plan.checkpoints];
  var candidates = [for (var i = 0; i < all.length; i++) i - skipped];
  if (isToday && settings.onlyWhenBehind) {
    candidates = [
      for (final i in candidates)
        if (consumedMl < idealTotalAt(settings, plan.logicalDay, all[i + skipped].at)) i,
    ];
  }
  final budget = settings.reminderBudget;
  if (budget != null) {
    final planned = budget - (isToday ? shownBeforePlan : 0);
    candidates = [for (final k in pickSpread(candidates.length, planned)) candidates[k]];
    final ahead = [
      for (final i in candidates)
        if (i >= 0) i,
    ];
    // Only matters if the budget was lowered after reminders already fired.
    final left = budget - (isToday ? shownToday : 0);
    return {for (final k in pickSpread(ahead.length, left)) ahead[k]};
  }
  return {
    for (final i in candidates)
      if (i >= 0) i,
  };
}

/// Reminders a fixed half-bottle schedule would have sent by [now], minus
/// the water reminders that actually fired. Never negative.
int skippedReminders({
  required RefillSettings settings,
  required DateTime logicalDay,
  required DateTime now,
  required int shown,
}) {
  final w = DayWindow(logicalDay: logicalDay, wakeMinute: settings.wakeMinute, sleepMinute: settings.sleepMinute);
  final fixed = buildPlan(
    PlanInput(
      settings: settings,
      logicalDay: logicalDay,
      now: w.reminderStart,
      consumedMl: 0,
      bottleLevel: 1,
      supplements: const [],
      doneSupplementIds: const {},
    ),
  );
  final due = fixed.checkpoints.where((c) => !c.at.isAfter(now)).length;
  return due > shown ? due - shown : 0;
}
