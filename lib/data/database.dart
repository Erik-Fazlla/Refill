import 'package:drift/drift.dart';

import '../core/models.dart';

part 'database.g.dart';

@DataClassName('SettingsRow')
class SettingsTable extends Table {
  @override
  String get tableName => 'settings';

  IntColumn get id => integer().withDefault(const Constant(1))();
  IntColumn get bottleMl => integer()();
  IntColumn get goalMl => integer()();
  IntColumn get wakeMinute => integer()();
  IntColumn get sleepMinute => integer()();
  IntColumn get snoozeMinutes => integer().withDefault(const Constant(30))();
  IntColumn get weightKg => integer().nullable()();
  TextColumn get unit => text().withDefault(const Constant('ml'))();
  BoolColumn get remindersEnabled => boolean().withDefault(const Constant(true))();
  DateTimeColumn get quietUntil => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('IntakeRow')
class IntakeEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  /// [dayKey] of the logical day (yyyymmdd), stable across timezone changes.
  IntColumn get logicalDay => integer()();
  DateTimeColumn get at => dateTime()();
  IntColumn get ml => integer()();
  TextColumn get source => textEnum<IntakeSource>()();
  RealColumn get bottleLevelAfter => real().nullable()();
}

@DataClassName('SupplementRow')
class Supplements extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get dose => text()();
  IntColumn get minuteOfDay => integer()();
  IntColumn get weekdaysMask => integer()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
  /// Pills left; null means stock is not tracked (v2).
  IntColumn get stock => integer().nullable()();
  IntColumn get warnAt => integer().withDefault(const Constant(7))();
  IntColumn get pillsPerDose => integer().withDefault(const Constant(1))();
}

/// Named bottles; exactly one is active (v2).
@DataClassName('BottleRow')
class Bottles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get ml => integer()();
  BoolColumn get active => boolean().withDefault(const Constant(false))();
  IntColumn get sort => integer().withDefault(const Constant(0))();
}

@DataClassName('SupplementLogRow')
class SupplementLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get supplementId => integer().references(Supplements, #id)();
  /// [dayKey] of the logical day (yyyymmdd), stable across timezone changes.
  IntColumn get logicalDay => integer()();
  TextColumn get status => textEnum<SupplementStatus>()();
  DateTimeColumn get at => dateTime()();
}

@DataClassName('NotificationLogRow')
class NotificationLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => textEnum<NotificationKind>()();
  IntColumn get refId => integer().nullable()();
  DateTimeColumn get scheduledAt => dateTime()();
  DateTimeColumn get answeredAt => dateTime().nullable()();
  BoolColumn get nudged => boolean().withDefault(const Constant(false))();
}

@DriftDatabase(tables: [SettingsTable, IntakeEntries, Supplements, SupplementLogs, NotificationLogs, Bottles])
class RefillDatabase extends _$RefillDatabase {
  RefillDatabase(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(supplements, supplements.stock);
            await m.addColumn(supplements, supplements.warnAt);
            await m.addColumn(supplements, supplements.pillsPerDose);
            await m.createTable(bottles);
            final settings = await select(settingsTable).getSingleOrNull();
            if (settings != null) {
              await into(bottles).insert(BottlesCompanion.insert(
                  name: 'My bottle', ml: settings.bottleMl, active: const Value(true)));
            }
          }
        },
      );
}
