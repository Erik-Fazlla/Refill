import 'package:drift/drift.dart';

import '../core/day_window.dart';
import '../core/models.dart';
import 'database.dart';

class RefillRepository {
  RefillRepository(this._db);

  final RefillDatabase _db;

  Future<RefillSettings?> loadSettings() async {
    final row = await (_db.select(_db.settingsTable)..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    if (row == null) return null;
    return RefillSettings(
      bottleMl: row.bottleMl,
      goalMl: row.goalMl,
      wakeMinute: row.wakeMinute,
      sleepMinute: row.sleepMinute,
      snoozeMinutes: row.snoozeMinutes,
    );
  }

  Future<void> saveSettings(RefillSettings s) =>
      _db.into(_db.settingsTable).insertOnConflictUpdate(SettingsTableCompanion.insert(
            id: const Value(1),
            bottleMl: s.bottleMl,
            goalMl: s.goalMl,
            wakeMinute: s.wakeMinute,
            sleepMinute: s.sleepMinute,
            snoozeMinutes: Value(s.snoozeMinutes),
          ));

  Future<void> addIntake({
    required DateTime logicalDay,
    required DateTime at,
    required int ml,
    required IntakeSource source,
    double? bottleLevelAfter,
  }) =>
      _db.into(_db.intakeEntries).insert(IntakeEntriesCompanion.insert(
            logicalDay: dayKey(logicalDay),
            at: at,
            ml: ml,
            source: source,
            bottleLevelAfter: Value(bottleLevelAfter),
          ));

  Future<int> consumedMl(DateTime logicalDay) async {
    final rows = await (_db.select(_db.intakeEntries)
          ..where((t) => t.logicalDay.equals(dayKey(logicalDay))))
        .get();
    return rows.fold<int>(0, (sum, r) => sum + r.ml);
  }

  Future<double> bottleLevel(DateTime logicalDay) async {
    final row = await (_db.select(_db.intakeEntries)
          ..where((t) => t.logicalDay.equals(dayKey(logicalDay)) & t.bottleLevelAfter.isNotNull())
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
  }) =>
      _db.into(_db.supplements).insert(SupplementsCompanion.insert(
            name: name,
            dose: dose,
            minuteOfDay: minuteOfDay,
            weekdaysMask: weekdaysToMask(weekdays),
          ));

  Future<void> setSupplementActive(int id, {required bool active}) =>
      (_db.update(_db.supplements)..where((t) => t.id.equals(id)))
          .write(SupplementsCompanion(active: Value(active)));

  Future<List<SupplementSpec>> activeSupplements() async {
    final rows = await (_db.select(_db.supplements)
          ..where((t) => t.active.equals(true))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    return [
      for (final r in rows)
        SupplementSpec(
          id: r.id,
          name: r.name,
          dose: r.dose,
          minuteOfDay: r.minuteOfDay,
          weekdays: maskToWeekdays(r.weekdaysMask),
        ),
    ];
  }

  Future<void> logSupplement({
    required int supplementId,
    required DateTime logicalDay,
    required SupplementStatus status,
    required DateTime at,
  }) =>
      _db.into(_db.supplementLogs).insert(SupplementLogsCompanion.insert(
            supplementId: supplementId,
            logicalDay: dayKey(logicalDay),
            status: status,
            at: at,
          ));

  /// Supplements taken or skipped on [logicalDay]: both stop the reminder.
  Future<Set<int>> doneSupplementIds(DateTime logicalDay) async {
    final rows = await (_db.select(_db.supplementLogs)
          ..where((t) => t.logicalDay.equals(dayKey(logicalDay))))
        .get();
    return {for (final r in rows) r.supplementId};
  }
}
