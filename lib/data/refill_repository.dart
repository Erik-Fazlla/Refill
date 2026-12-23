import 'package:drift/drift.dart';

import '../core/day_window.dart';
import '../core/models.dart';
import 'backup.dart';
import 'database.dart';

class RefillRepository {
  RefillRepository(this._db);

  final RefillDatabase _db;

  BackupCodec get backup => BackupCodec(_db);

  Future<RefillSettings?> loadSettings() async {
    final row = await (_db.select(_db.settingsTable)..where((t) => t.id.equals(1))).getSingleOrNull();
    if (row == null) return null;
    return RefillSettings(
      bottleMl: row.bottleMl,
      goalMl: row.goalMl,
      wakeMinute: row.wakeMinute,
      sleepMinute: row.sleepMinute,
      snoozeMinutes: row.snoozeMinutes,
      remindersEnabled: row.remindersEnabled,
      quietUntil: row.quietUntil,
      onlyWhenBehind: row.onlyWhenBehind,
      reminderBudget: row.reminderBudget,
      healthSync: row.healthSync,
      markHeightCm: row.markHeightCm,
    );
  }

  /// Saves settings and keeps the active bottle's size equal to
  /// [RefillSettings.bottleMl] (creating "My bottle" the first time).
  Future<void> saveSettings(RefillSettings s) => _db.transaction(() async {
    await _saveSettingsRow(s);
    final active = await (_db.select(_db.bottles)..where((t) => t.active.equals(true))).getSingleOrNull();
    if (active == null) {
      await _db
          .into(_db.bottles)
          .insert(BottlesCompanion.insert(name: 'My bottle', ml: s.bottleMl, active: const Value(true)));
    } else if (active.ml != s.bottleMl) {
      await (_db.update(
        _db.bottles,
      )..where((t) => t.id.equals(active.id))).write(BottlesCompanion(ml: Value(s.bottleMl)));
    }
  });

  Future<void> _saveSettingsRow(RefillSettings s) => _db
      .into(_db.settingsTable)
      .insertOnConflictUpdate(
        SettingsTableCompanion.insert(
          id: const Value(1),
          bottleMl: s.bottleMl,
          goalMl: s.goalMl,
          wakeMinute: s.wakeMinute,
          sleepMinute: s.sleepMinute,
          snoozeMinutes: Value(s.snoozeMinutes),
          remindersEnabled: Value(s.remindersEnabled),
          quietUntil: Value(s.quietUntil),
          onlyWhenBehind: Value(s.onlyWhenBehind),
          reminderBudget: Value(s.reminderBudget),
          healthSync: Value(s.healthSync),
          markHeightCm: Value(s.markHeightCm),
        ),
      );

  /// Runs [action] atomically: everything it writes is rolled back if it throws.
  Future<T> transaction<T>(Future<T> Function() action) => _db.transaction(action);

  /// Records that a notification was answered. False if it already was, so a
  /// double tap or a retried action never writes twice.
  Future<bool> claimAnswer({
    required NotificationKind kind,
    required int refId,
    required DateTime scheduledAt,
    required DateTime at,
  }) async {
    final existing =
        await (_db.select(_db.notificationLogs)
              ..where((t) => t.kind.equalsValue(kind) & t.refId.equals(refId) & t.scheduledAt.equals(scheduledAt)))
            .getSingleOrNull();
    if (existing != null) return false;
    await _db
        .into(_db.notificationLogs)
        .insert(
          NotificationLogsCompanion.insert(
            kind: kind,
            refId: Value(refId),
            scheduledAt: scheduledAt,
            answeredAt: Value(at),
          ),
        );
    return true;
  }

  /// Reminders answered "Later" that were scheduled after [since], as
  /// (scheduled time, [ReminderPayload.nudgeRef]).
  Future<List<(DateTime, int)>> snoozedSince(DateTime since) async {
    final rows = await (_db.select(
      _db.notificationLogs,
    )..where((t) => t.kind.equalsValue(NotificationKind.nudge) & t.scheduledAt.isBiggerThanValue(since))).get();
    return [for (final r in rows) (r.scheduledAt, r.refId ?? 0)];
  }

  /// Total ml per logical day (keyed by [dayKey]) from [from] to [to] inclusive.
  Future<Map<int, int>> dailyTotals(DateTime from, DateTime to) async {
    final rows = await (_db.select(
      _db.intakeEntries,
    )..where((t) => t.logicalDay.isBetweenValues(dayKey(from), dayKey(to)))).get();
    final totals = <int, int>{};
    for (final r in rows) {
      totals[r.logicalDay] = (totals[r.logicalDay] ?? 0) + r.ml;
    }
    return totals;
  }

  Future<void> updateSupplement({
    required int id,
    required String name,
    required String dose,
    required int minuteOfDay,
    required Set<int> weekdays,
    int? stock,
    int warnAt = 7,
    SupplementTiming timing = SupplementTiming.any,
    int? apartFrom,
    int apartHours = 2,
  }) => (_db.update(_db.supplements)..where((t) => t.id.equals(id))).write(
    SupplementsCompanion(
      name: Value(name),
      dose: Value(dose),
      minuteOfDay: Value(minuteOfDay),
      weekdaysMask: Value(weekdaysToMask(weekdays)),
      stock: Value(stock),
      warnAt: Value(warnAt),
      timing: Value(timing),
      apartFrom: Value(apartFrom),
      apartHours: Value(apartHours),
    ),
  );

  Future<void> setStock(int id, int? stock) =>
      (_db.update(_db.supplements)..where((t) => t.id.equals(id))).write(SupplementsCompanion(stock: Value(stock)));

  Future<SupplementSpec?> supplementById(int id) async {
    final r = await (_db.select(_db.supplements)..where((t) => t.id.equals(id))).getSingleOrNull();
    return r == null ? null : _spec(r);
  }

  SupplementSpec _spec(SupplementRow r) => SupplementSpec(
    id: r.id,
    name: r.name,
    dose: r.dose,
    minuteOfDay: r.minuteOfDay,
    weekdays: maskToWeekdays(r.weekdaysMask),
    stock: r.stock,
    warnAt: r.warnAt,
    pillsPerDose: r.pillsPerDose,
    timing: r.timing,
    apartFrom: r.apartFrom,
    apartHours: r.apartHours,
  );

  Future<void> addIntake({
    required DateTime logicalDay,
    required DateTime at,
    required int ml,
    required IntakeSource source,
    double? bottleLevelAfter,
  }) => _db
      .into(_db.intakeEntries)
      .insert(
        IntakeEntriesCompanion.insert(
          logicalDay: dayKey(logicalDay),
          at: at,
          ml: ml,
          source: source,
          bottleLevelAfter: Value(bottleLevelAfter),
        ),
      );

  Future<int> consumedMl(DateTime logicalDay) async {
    final rows = await (_db.select(_db.intakeEntries)..where((t) => t.logicalDay.equals(dayKey(logicalDay)))).get();
    return rows.fold<int>(0, (sum, r) => sum + r.ml);
  }

  /// When the bottle was last answered (notification or in-app) on [logicalDay].
  Future<DateTime?> lastBottleAnswerAt(DateTime logicalDay) async {
    final row =
        await (_db.select(_db.intakeEntries)
              ..where((t) => t.logicalDay.equals(dayKey(logicalDay)) & t.source.equalsValue(IntakeSource.bottle))
              ..orderBy([(t) => OrderingTerm.desc(t.at)])
              ..limit(1))
            .getSingleOrNull();
    return row?.at;
  }

  /// The latest bottle level on [logicalDay], or the one known at [asOf].
  Future<double> bottleLevel(DateTime logicalDay, {DateTime? asOf}) async {
    final row =
        await (_db.select(_db.intakeEntries)
              ..where((t) => t.logicalDay.equals(dayKey(logicalDay)) & t.bottleLevelAfter.isNotNull())
              ..where((t) => asOf == null ? const Constant(true) : t.at.isSmallerOrEqualValue(asOf))
              ..orderBy([(t) => OrderingTerm.desc(t.at), (t) => OrderingTerm.desc(t.id)])
              ..limit(1))
            .getSingleOrNull();
    return row?.bottleLevelAfter ?? 1.0;
  }

  Future<int> addSupplement({
    required String name,
    required String dose,
    required int minuteOfDay,
    required Set<int> weekdays,
    int? stock,
    int warnAt = 7,
    SupplementTiming timing = SupplementTiming.any,
    int? apartFrom,
    int apartHours = 2,
  }) => _db
      .into(_db.supplements)
      .insert(
        SupplementsCompanion.insert(
          name: name,
          dose: dose,
          minuteOfDay: minuteOfDay,
          weekdaysMask: weekdaysToMask(weekdays),
          stock: Value(stock),
          warnAt: Value(warnAt),
          timing: Value(timing),
          apartFrom: Value(apartFrom),
          apartHours: Value(apartHours),
        ),
      );

  Future<void> setSupplementActive(int id, {required bool active}) =>
      (_db.update(_db.supplements)..where((t) => t.id.equals(id))).write(SupplementsCompanion(active: Value(active)));

  Future<List<SupplementSpec>> activeSupplements() async {
    final rows =
        await (_db.select(_db.supplements)
              ..where((t) => t.active.equals(true))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    return [for (final r in rows) _spec(r)];
  }

  Future<void> logSupplement({
    required int supplementId,
    required DateTime logicalDay,
    required SupplementStatus status,
    required DateTime at,
  }) => _db
      .into(_db.supplementLogs)
      .insert(
        SupplementLogsCompanion.insert(
          supplementId: supplementId,
          logicalDay: dayKey(logicalDay),
          status: status,
          at: at,
        ),
      );

  /// Supplements taken or skipped on [logicalDay]: both stop the reminder.
  Future<Set<int>> doneSupplementIds(DateTime logicalDay) async {
    final rows = await (_db.select(_db.supplementLogs)..where((t) => t.logicalDay.equals(dayKey(logicalDay)))).get();
    return {for (final r in rows) r.supplementId};
  }

  /// The latest status logged for [supplementId] on [logicalDay], if any.
  Future<SupplementStatus?> supplementStatus(int supplementId, DateTime logicalDay) async {
    final row =
        await (_db.select(_db.supplementLogs)
              ..where((t) => t.supplementId.equals(supplementId) & t.logicalDay.equals(dayKey(logicalDay)))
              ..orderBy([(t) => OrderingTerm.desc(t.at), (t) => OrderingTerm.desc(t.id)])
              ..limit(1))
            .getSingleOrNull();
    return row?.status;
  }

  /// Number of intake rows; lets a retry tell whether a write already landed.
  Future<int> intakeCount() async {
    final count = _db.intakeEntries.id.count();
    return (await (_db.selectOnly(_db.intakeEntries)..addColumns([count])).getSingle()).read(count) ?? 0;
  }

  // ---- Bottles ----

  Future<List<Bottle>> bottles() async {
    final rows = await (_db.select(
      _db.bottles,
    )..orderBy([(t) => OrderingTerm.asc(t.sort), (t) => OrderingTerm.asc(t.id)])).get();
    return [for (final r in rows) Bottle(id: r.id, name: r.name, ml: r.ml, active: r.active)];
  }

  Future<int> addBottle({required String name, required int ml}) async {
    final count = (await bottles()).length;
    return _db.into(_db.bottles).insert(BottlesCompanion.insert(name: name, ml: ml, sort: Value(count)));
  }

  /// Rename or resize. Resizing the active bottle also changes the plan size.
  Future<void> updateBottle({required int id, required String name, required int ml}) => _db.transaction(() async {
    await (_db.update(
      _db.bottles,
    )..where((t) => t.id.equals(id))).write(BottlesCompanion(name: Value(name), ml: Value(ml)));
    final row = await (_db.select(_db.bottles)..where((t) => t.id.equals(id))).getSingle();
    if (row.active) {
      await (_db.update(
        _db.settingsTable,
      )..where((t) => t.id.equals(1))).write(SettingsTableCompanion(bottleMl: Value(ml)));
    }
  });

  /// False (and nothing deleted) for the active bottle or the last one.
  Future<bool> deleteBottle(int id) => _db.transaction(() async {
    final all = await bottles();
    final target = all.where((b) => b.id == id).firstOrNull;
    if (target == null || target.active || all.length <= 1) return false;
    await (_db.delete(_db.bottles)..where((t) => t.id.equals(id))).go();
    return true;
  });

  /// Make [id] the active bottle. It starts full: a 0 ml marker entry at
  /// level 1.0 resets today's bottle level, and the plan uses its size.
  Future<void> activateBottle(int id, {required DateTime logicalDay, required DateTime at}) => _db.transaction(
    () async {
      final row = await (_db.select(_db.bottles)..where((t) => t.id.equals(id))).getSingle();
      await _db.update(_db.bottles).write(const BottlesCompanion(active: Value(false)));
      await (_db.update(_db.bottles)..where((t) => t.id.equals(id))).write(const BottlesCompanion(active: Value(true)));
      await (_db.update(
        _db.settingsTable,
      )..where((t) => t.id.equals(1))).write(SettingsTableCompanion(bottleMl: Value(row.ml)));
      await addIntake(logicalDay: logicalDay, at: at, ml: 0, source: IntakeSource.bottle, bottleLevelAfter: 1.0);
    },
  );

  /// Records today's water reminders after a replan: any still-scheduled
  /// reminder whose time has passed fired, so it is kept as shown; the rest
  /// are replaced by [scheduled].
  Future<void> recordScheduledReminders(List<(DateTime logicalDay, DateTime at)> scheduled, DateTime now) =>
      _db.transaction(() async {
        final key = dayKey(now);
        await markFiredReminders(now);
        await (_db.delete(
          _db.reminderEvents,
        )..where((t) => t.shown.equals(false) | t.dayKey.isSmallerThanValue(key - 100))).go();
        await _db.batch(
          (b) => b.insertAll(_db.reminderEvents, [
            for (final (day, at) in scheduled)
              if (at.isAfter(now)) ReminderEventsCompanion.insert(dayKey: dayKey(day), at: at),
          ]),
        );
      });

  /// Scheduled water reminders whose time has passed fired: mark them shown.
  Future<void> markFiredReminders(DateTime now) =>
      (_db.update(_db.reminderEvents)..where((t) => t.shown.equals(false) & t.at.isSmallerOrEqualValue(now))).write(
        const ReminderEventsCompanion(shown: Value(true)),
      );

  /// Whether any water reminder was tracked for [logicalDay] yet (before
  /// the first replan after upgrading, nothing was).
  Future<bool> remindersTracked(DateTime logicalDay) async =>
      (await (_db.select(_db.reminderEvents)
                ..where((t) => t.dayKey.equals(dayKey(logicalDay)))
                ..limit(1))
              .get())
          .isNotEmpty;

  /// Water reminders that fired on [logicalDay] (as of the last replan).
  Future<int> shownReminders(DateTime logicalDay) async => (await shownReminderTimes(logicalDay)).length;

  Future<List<DateTime>> shownReminderTimes(DateTime logicalDay) async {
    final rows = await (_db.select(
      _db.reminderEvents,
    )..where((t) => t.dayKey.equals(dayKey(logicalDay)) & t.shown.equals(true))).get();
    return [for (final r in rows) r.at];
  }

  /// When something was last logged on [logicalDay]: a drink, a bottle
  /// answer or a bottle switch.
  Future<DateTime?> lastIntakeAt(DateTime logicalDay) async {
    final max = _db.intakeEntries.at.max();
    return (await (_db.selectOnly(_db.intakeEntries)
              ..addColumns([max])
              ..where(_db.intakeEntries.logicalDay.equals(dayKey(logicalDay))))
            .getSingle())
        .read(max);
  }

  Future<int> healthSyncedId() async =>
      (await (_db.select(_db.settingsTable)..where((t) => t.id.equals(1))).getSingleOrNull())?.healthSyncedId ?? 0;

  Future<void> setHealthSyncedId(int id) =>
      _db.update(_db.settingsTable).write(SettingsTableCompanion(healthSyncedId: Value(id)));

  /// Intake entries with ml > 0 and id above [afterId], oldest first.
  Future<List<(int id, DateTime at, int ml)>> intakeAfter(int afterId) async {
    final rows =
        await (_db.select(_db.intakeEntries)
              ..where((t) => t.id.isBiggerThanValue(afterId) & t.ml.isBiggerThanValue(0))
              ..orderBy([(t) => OrderingTerm.asc(t.id)]))
            .get();
    return [for (final r in rows) (r.id, r.at, r.ml)];
  }

  Future<int> maxIntakeId() async {
    final max = _db.intakeEntries.id.max();
    return await (_db.selectOnly(_db.intakeEntries)..addColumns([max])).map((r) => r.read(max)).getSingle() ?? 0;
  }

  /// Highest intake id logged before [t]; turning Health Connect on starts
  /// after it, so only today and later are sent.
  Future<int> maxIntakeIdBefore(DateTime t) async {
    final max = _db.intakeEntries.id.max();
    return await (_db.selectOnly(_db.intakeEntries)
              ..addColumns([max])
              ..where(_db.intakeEntries.at.isSmallerThanValue(t)))
            .map((r) => r.read(max))
            .getSingle() ??
        0;
  }
}
