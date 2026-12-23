import 'dart:math' as math;

import 'bottle.dart';
import 'day_window.dart';
import 'models.dart';

const maxCheckpoints = 12;
const minGapMinutes = 30;
const maxMlPerHour = 800;

class PlanInput {
  const PlanInput({
    required this.settings,
    required this.logicalDay,
    required this.now,
    required this.consumedMl,
    required this.bottleLevel,
    required this.supplements,
    required this.doneSupplementIds,
    this.anchor,
  });

  final RefillSettings settings;
  final DateTime logicalDay;
  final DateTime now;
  final int consumedMl;
  final double bottleLevel;
  final List<SupplementSpec> supplements;
  final Set<int> doneSupplementIds;

  /// When the day last changed: the latest intake of [logicalDay], or its
  /// start if nothing was logged. Checkpoint times are spaced from here, so
  /// replanning without drinking never moves a reminder. Null means [now].
  final DateTime? anchor;
}

class Checkpoint {
  const Checkpoint({required this.at, required this.targetTotalMl, required this.targetLevel});

  final DateTime at;
  final int targetTotalMl;

  /// Bottle level (0–1) the user should be at, given refills along the way.
  final double targetLevel;
}

class SupplementReminder {
  const SupplementReminder({required this.supplementId, required this.at, this.mergedCheckpointIndex});

  final int supplementId;
  final DateTime at;

  /// Index into [Plan.checkpoints] when merged into a water reminder;
  /// negative ones count back from the end of [Plan.missed].
  final int? mergedCheckpointIndex;
}

class Plan {
  const Plan({
    required this.logicalDay,
    required this.checkpoints,
    required this.supplements,
    required this.dayEndCheckAt,
    required this.projectedTotalMl,
    required this.goalReached,
    this.missed = const [],
    this.overdueSupplements = const [],
  });

  final DateTime logicalDay;

  /// Checkpoints still ahead.
  final List<Checkpoint> checkpoints;

  /// Checkpoints since the anchor whose time has passed without an intake.
  final List<Checkpoint> missed;
  final List<SupplementReminder> supplements;

  /// Supplements already announced, neither taken nor skipped, whose nudge may
  /// still be ahead. [SupplementReminder.at] is their own time.
  final List<SupplementReminder> overdueSupplements;
  final DateTime? dayEndCheckAt;
  final int projectedTotalMl;
  final bool goalReached;
}

Plan buildPlan(PlanInput input) {
  final s = input.settings;
  final window = DayWindow(logicalDay: input.logicalDay, wakeMinute: s.wakeMinute, sleepMinute: s.sleepMinute);
  final remaining = s.goalMl - input.consumedMl;
  final goalReached = remaining <= 0;

  final (missed, checkpoints) = goalReached ? (<Checkpoint>[], <Checkpoint>[]) : _checkpoints(input, window, remaining);
  final (supplements, overdue) = _supplements(input, window, missed, checkpoints);
  final projected = checkpoints.isEmpty ? input.consumedMl : checkpoints.last.targetTotalMl;

  return Plan(
    logicalDay: input.logicalDay,
    checkpoints: checkpoints,
    missed: missed,
    supplements: supplements,
    overdueSupplements: overdue,
    dayEndCheckAt: !goalReached && window.dayEndCheck.isAfter(input.now) ? window.dayEndCheck : null,
    projectedTotalMl: math.max(projected, input.consumedMl),
    goalReached: goalReached,
  );
}

/// The day's checkpoints from the anchor on, split into (missed, ahead).
(List<Checkpoint>, List<Checkpoint>) _checkpoints(PlanInput input, DayWindow window, int remaining) {
  final s = input.settings;
  final anchor = input.anchor;
  final since = anchor == null || anchor.isAfter(input.now) ? input.now : anchor;
  final from = since.isAfter(window.reminderStart) ? since : window.reminderStart;
  final minutesLeft = window.reminderEnd.difference(from).inMinutes;
  if (minutesLeft <= 0) return ([], []);

  final reachable = math.min(remaining, _mlWithin(minutesLeft));
  if (reachable <= 0) return ([], []);

  var step = s.bottleMl / 2;
  final n0 = (reachable / step).ceil();
  var n = math.min(n0, math.min(maxCheckpoints, minutesLeft ~/ minGapMinutes));
  if (n < 1) return ([], []);
  if (n < n0) step = reachable / n;
  if (n > 1 && reachable - (n - 1) * step < step / 2) n -= 1;

  double drinkBy(int k) => k >= n ? reachable.toDouble() : math.min(k * step, reachable.toDouble());
  // Time comes from the unrounded amount so rounding can't shave a gap below 30 min.
  final all = [
    for (var k = 1; k <= n; k++)
      _checkpoint(input, from.add(Duration(minutes: (minutesLeft * drinkBy(k) / reachable).round())), drinkBy(k)),
  ];
  final missed = [
    for (final c in all)
      if (!c.at.isAfter(input.now)) c,
  ];
  if (missed.isEmpty) return ([], all);

  // Nothing was drunk at the missed checkpoints. The rest keep their times
  // and share the whole amount in half-bottle steps, never faster than the
  // pace cap allows from the last missed one.
  final left = n - missed.length;
  return (
    missed,
    [
      for (var j = 1; j <= left; j++)
        _checkpoint(
          input,
          all[missed.length + j - 1].at,
          math.min(
            drinkBy((j * n / left).round()),
            _mlWithin(all[missed.length + j - 1].at.difference(missed.last.at).inMinutes).toDouble(),
          ),
        ),
    ],
  );
}

/// The most the pace cap allows in [minutes].
int _mlWithin(int minutes) => (maxMlPerHour * minutes / 60).floor();

Checkpoint _checkpoint(PlanInput input, DateTime at, double exactDrink) {
  final drink = exactDrink.round();
  return Checkpoint(
    at: at,
    targetTotalMl: input.consumedMl + drink,
    targetLevel: levelAfterDrinking(level: input.bottleLevel, drinkMl: drink, bottleMl: input.settings.bottleMl),
  );
}

/// When [sup] fires on [window]'s logical day: a time before wake time falls
/// on the next calendar date.
DateTime supplementFireTime(SupplementSpec sup, DayWindow window) =>
    window.at(sup.minuteOfDay < window.wakeMinute ? sup.minuteOfDay + 1440 : sup.minuteOfDay);

/// How long after a reminder its one follow-up comes.
const nudgeDelay = Duration(minutes: 20);

/// A supplement joins a water reminder up to this long before its own time.
/// After its time it waits at most [nudgeDelay], so it is still reminded if
/// a drink moves that water reminder away.
const mergeWindowMinutes = 30;

/// Undone supplements split into (still to announce, already announced and due
/// for a nudge).
(List<SupplementReminder>, List<SupplementReminder>) _supplements(
  PlanInput input,
  DayWindow window,
  List<Checkpoint> missed,
  List<Checkpoint> checkpoints,
) {
  final ahead = <SupplementReminder>[];
  final overdue = <SupplementReminder>[];
  for (final sup in input.supplements) {
    if (input.doneSupplementIds.contains(sup.id)) continue;
    final at = supplementFireTime(sup, window);
    if (!sup.weekdays.contains(at.weekday)) continue;
    final past = !at.isAfter(input.now);

    // Once its own time has passed, a supplement stays with the water
    // reminder it was merged into, whether that is still ahead or has fired.
    int? merged;
    var best = mergeWindowMinutes + 1;
    for (var i = past ? -missed.length : 0; i < checkpoints.length; i++) {
      final late = (i < 0 ? missed[missed.length + i] : checkpoints[i]).at.difference(at);
      final gap = late.inMinutes.abs();
      if (gap < best && late < nudgeDelay) {
        best = gap;
        merged = i;
      }
    }
    if (merged != null && merged >= 0) {
      ahead.add(SupplementReminder(supplementId: sup.id, at: checkpoints[merged].at, mergedCheckpointIndex: merged));
    } else if (!past) {
      ahead.add(SupplementReminder(supplementId: sup.id, at: at));
    } else if (merged == -1 || at.add(nudgeDelay).isAfter(input.now)) {
      overdue.add(SupplementReminder(supplementId: sup.id, at: at, mergedCheckpointIndex: merged));
    }
  }
  return (ahead, overdue);
}
