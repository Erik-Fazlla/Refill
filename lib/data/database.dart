import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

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

@DriftDatabase(tables: [SettingsTable, IntakeEntries, Supplements, SupplementLogs, NotificationLogs])
class RefillDatabase extends _$RefillDatabase {
  RefillDatabase(super.executor);

  /// The on-device database used by the app.
  factory RefillDatabase.open() => RefillDatabase(driftDatabase(name: 'refill'));

  @override
  int get schemaVersion => 1;
}
