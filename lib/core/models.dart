/// User settings the planner needs. Times are minutes from midnight.
class RefillSettings {
  const RefillSettings({
    required this.bottleMl,
    required this.goalMl,
    required this.wakeMinute,
    required this.sleepMinute,
    this.snoozeMinutes = 30,
    this.remindersEnabled = true,
    this.quietUntil,
    this.onlyWhenBehind = false,
    this.reminderBudget,
    this.healthSync = false,
    this.markHeightCm = 20,
  });

  final int bottleMl;
  final int goalMl;
  final int wakeMinute;
  final int sleepMinute;
  final int snoozeMinutes;
  final bool remindersEnabled;

  /// Today's reminders are paused until this instant ("Pause for today").
  final DateTime? quietUntil;

  /// Silence checkpoints the user is already ahead of.
  final bool onlyWhenBehind;

  /// Most water reminders a day; null means no limit.
  final int? reminderBudget;

  /// Write intake to Health Connect.
  final bool healthSync;

  /// Water height of the real bottle in cm, for printed time marks.
  final int markHeightCm;

  RefillSettings copyWith({
    int? bottleMl,
    int? goalMl,
    int? wakeMinute,
    int? sleepMinute,
    int? snoozeMinutes,
    bool? remindersEnabled,
    DateTime? quietUntil,
    bool clearQuiet = false,
    bool? onlyWhenBehind,
    int? reminderBudget,
    bool clearBudget = false,
    bool? healthSync,
    int? markHeightCm,
  }) => RefillSettings(
    bottleMl: bottleMl ?? this.bottleMl,
    goalMl: goalMl ?? this.goalMl,
    wakeMinute: wakeMinute ?? this.wakeMinute,
    sleepMinute: sleepMinute ?? this.sleepMinute,
    snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
    remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    quietUntil: clearQuiet ? null : (quietUntil ?? this.quietUntil),
    onlyWhenBehind: onlyWhenBehind ?? this.onlyWhenBehind,
    reminderBudget: clearBudget ? null : (reminderBudget ?? this.reminderBudget),
    healthSync: healthSync ?? this.healthSync,
    markHeightCm: markHeightCm ?? this.markHeightCm,
  );
}

enum IntakeSource { bottle, quick, dayEndFix }

enum SupplementStatus { taken, skipped }

enum SupplementTiming { any, withFood, emptyStomach }

enum NotificationKind { checkpoint, nudge, supplement, merged, dayEnd, goalReached, widget }

/// A supplement as the planner sees it. [weekdays] uses DateTime.weekday (1 = Monday … 7 = Sunday).
class SupplementSpec {
  const SupplementSpec({
    required this.id,
    required this.name,
    required this.dose,
    required this.minuteOfDay,
    required this.weekdays,
    this.stock,
    this.warnAt = 7,
    this.pillsPerDose = 1,
    this.timing = SupplementTiming.any,
    this.apartFrom,
    this.apartHours = 2,
  });

  final int id;
  final String name;
  final String dose;
  final int minuteOfDay;
  final Set<int> weekdays;

  /// Pills left; null when not tracked.
  final int? stock;
  final int warnAt;
  final int pillsPerDose;

  final SupplementTiming timing;

  /// Keep at least [apartHours] hours away from this supplement's time.
  final int? apartFrom;
  final int apartHours;

  bool get lowStock => stock != null && stock! <= warnAt;
}

const everyDayMask = 127;

int weekdaysToMask(Set<int> weekdays) => weekdays.fold(0, (mask, d) => mask | (1 << (d - 1)));

Set<int> maskToWeekdays(int mask) => {
  for (var d = 1; d <= 7; d++)
    if (mask & (1 << (d - 1)) != 0) d,
};

/// A named bottle the user drinks from. Exactly one is active; its size is
/// mirrored in [RefillSettings.bottleMl] so the planner stays unchanged.
class Bottle {
  const Bottle({required this.id, required this.name, required this.ml, required this.active});

  final int id;
  final String name;
  final int ml;
  final bool active;
}
