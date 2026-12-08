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
  });

  final RefillSettings settings;
  final DateTime logicalDay;
  final DateTime now;
  final int consumedMl;
  final double bottleLevel;
  final List<SupplementSpec> supplements;
  final Set<int> doneSupplementIds;
}

class Checkpoint {
  const Checkpoint({required this.at, required this.targetTotalMl, required this.targetLevel});

  final DateTime at;
  final int targetTotalMl;

  /// Bottle level (0–1) the user should be at, given refills along the way.
  final double targetLevel;
}

class SupplementReminder {
  const SupplementReminder({
    required this.supplementId,
    required this.at,
    this.mergedCheckpointIndex,
  });

  final int supplementId;
  final DateTime at;

  /// Index into [Plan.checkpoints] when merged into a water reminder.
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
  });

  final DateTime logicalDay;
  final List<Checkpoint> checkpoints;
  final List<SupplementReminder> supplements;
  final DateTime? dayEndCheckAt;
  final int projectedTotalMl;
  final bool goalReached;
}

Plan buildPlan(PlanInput input) {
  final s = input.settings;
  final window = DayWindow(
    logicalDay: input.logicalDay,
    wakeMinute: s.wakeMinute,
    sleepMinute: s.sleepMinute,
  );
  final remaining = s.goalMl - input.consumedMl;
  final goalReached = remaining <= 0;

  final checkpoints = goalReached
      ? <Checkpoint>[]
      : _checkpoints(input, window, remaining);
  final projected = checkpoints.isEmpty
      ? input.consumedMl
      : checkpoints.last.targetTotalMl;

  return Plan(
    logicalDay: input.logicalDay,
    checkpoints: checkpoints,
    supplements: _supplements(input, window, checkpoints),
    dayEndCheckAt: !goalReached && window.dayEndCheck.isAfter(input.now)
        ? window.dayEndCheck
        : null,
    projectedTotalMl: math.max(projected, input.consumedMl),
    goalReached: goalReached,
  );
}

List<Checkpoint> _checkpoints(PlanInput input, DayWindow window, int remaining) {
  final s = input.settings;
  final from = input.now.isAfter(window.reminderStart) ? input.now : window.reminderStart;
  final minutesLeft = window.reminderEnd.difference(from).inMinutes;
  if (minutesLeft <= 0) return [];

  final reachable = math.min(remaining, (maxMlPerHour * minutesLeft / 60).floor());
  if (reachable <= 0) return [];

  var step = s.bottleMl / 2;
  final n0 = (reachable / step).ceil();
  var n = math.min(n0, math.min(maxCheckpoints, minutesLeft ~/ minGapMinutes));
  if (n < 1) return [];
  if (n < n0) step = reachable / n;
  if (n > 1 && reachable - (n - 1) * step < step / 2) n -= 1;

  return [
    for (var k = 1; k <= n; k++)
      _checkpoint(
        input: input,
        from: from,
        minutesLeft: minutesLeft,
        reachable: reachable,
        exactDrink: k == n ? reachable.toDouble() : math.min(k * step, reachable.toDouble()),
      ),
  ];
}

Checkpoint _checkpoint({
  required PlanInput input,
  required DateTime from,
  required int minutesLeft,
  required int reachable,
  required double exactDrink,
}) {
  // Time comes from the unrounded amount so rounding can't shave a gap below 30 min.
  final drink = exactDrink.round();
  return Checkpoint(
    at: from.add(Duration(minutes: (minutesLeft * exactDrink / reachable).round())),
    targetTotalMl: input.consumedMl + drink,
    targetLevel: levelAfterDrinking(
      level: input.bottleLevel,
      drinkMl: drink,
      bottleMl: input.settings.bottleMl,
    ),
  );
}

/// When [sup] fires on [window]'s logical day: a time before wake time falls
/// on the next calendar date.
DateTime supplementFireTime(SupplementSpec sup, DayWindow window) => window.at(
    sup.minuteOfDay < window.wakeMinute ? sup.minuteOfDay + 1440 : sup.minuteOfDay);

const mergeWindowMinutes = 30;

List<SupplementReminder> _supplements(
  PlanInput input,
  DayWindow window,
  List<Checkpoint> checkpoints,
) {
  final reminders = <SupplementReminder>[];
  for (final sup in input.supplements) {
    if (input.doneSupplementIds.contains(sup.id)) continue;
    final at = supplementFireTime(sup, window);
    if (!sup.weekdays.contains(at.weekday)) continue;
    if (!at.isAfter(input.now)) continue;

    int? merged;
    var best = mergeWindowMinutes + 1;
    for (var i = 0; i < checkpoints.length; i++) {
      final gap = checkpoints[i].at.difference(at).inMinutes.abs();
      if (gap < best) {
        best = gap;
        merged = i;
      }
    }
    reminders.add(SupplementReminder(
      supplementId: sup.id,
      at: merged == null ? at : checkpoints[merged].at,
      mergedCheckpointIndex: merged,
    ));
  }
  return reminders;
}
