/// User settings the planner needs. Times are minutes from midnight.
class RefillSettings {
  const RefillSettings({
    required this.bottleMl,
    required this.goalMl,
    required this.wakeMinute,
    required this.sleepMinute,
    this.snoozeMinutes = 30,
  });

  final int bottleMl;
  final int goalMl;
  final int wakeMinute;
  final int sleepMinute;
  final int snoozeMinutes;
}

enum IntakeSource { bottle, quick, dayEndFix }

enum SupplementStatus { taken, skipped }

enum NotificationKind { checkpoint, nudge, supplement, merged, dayEnd, goalReached }

/// A supplement as the planner sees it. [weekdays] uses DateTime.weekday (1 = Monday … 7 = Sunday).
class SupplementSpec {
  const SupplementSpec({
    required this.id,
    required this.name,
    required this.dose,
    required this.minuteOfDay,
    required this.weekdays,
  });

  final int id;
  final String name;
  final String dose;
  final int minuteOfDay;
  final Set<int> weekdays;
}

const everyDayMask = 127;

int weekdaysToMask(Set<int> weekdays) =>
    weekdays.fold(0, (mask, d) => mask | (1 << (d - 1)));

Set<int> maskToWeekdays(int mask) => {
      for (var d = 1; d <= 7; d++)
        if (mask & (1 << (d - 1)) != 0) d,
    };
