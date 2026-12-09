import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;

import '../core/day_window.dart';
import '../core/models.dart';
import 'database.dart';

const backupAppId = 'refill';

class BackupFormatException implements Exception {
  const BackupFormatException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// A decoded backup file: rows per table as drift JSON, plus a summary for
/// the confirm dialog.
class BackupData {
  const BackupData({required this.schema, required this.tables});

  final int schema;
  final Map<String, List<Map<String, dynamic>>> tables;

  List<Map<String, dynamic>> rows(String table) => tables[table] ?? const [];

  int get intakeCount => rows('intake_entries').length;

  /// First and last logical day with water logged, or null if none.
  (DateTime, DateTime)? get range {
    final days = [for (final r in rows('intake_entries')) r['logicalDay'] as int]..sort();
    return days.isEmpty ? null : (dayFromKey(days.first), dayFromKey(days.last));
  }
}

/// Export and import of every user table. Notification dedupe logs are left
/// out: they only matter for reminders already on screen.
class BackupCodec {
  const BackupCodec(this.db);

  final RefillDatabase db;

  Future<String> export(DateTime now) async {
    final tables = <String, List<Map<String, dynamic>>>{
      'settings': [for (final r in await db.select(db.settingsTable).get()) r.toJson()],
      'intake_entries': [for (final r in await db.select(db.intakeEntries).get()) r.toJson()],
      'supplements': [for (final r in await db.select(db.supplements).get()) r.toJson()],
      'supplement_logs': [for (final r in await db.select(db.supplementLogs).get()) r.toJson()],
      'bottles': [for (final r in await db.select(db.bottles).get()) r.toJson()],
    };
    return const JsonEncoder.withIndent(
      ' ',
    ).convert({'app': backupAppId, 'schema': db.schemaVersion, 'exportedAt': now.toIso8601String(), 'tables': tables});
  }

  BackupData decode(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw const BackupFormatException('This file is not a Refill backup.');
    }
    if (json is! Map || json['app'] != backupAppId || json['tables'] is! Map) {
      throw const BackupFormatException('This file is not a Refill backup.');
    }
    final schema = json['schema'];
    if (schema is! int) throw const BackupFormatException('This file is not a Refill backup.');
    if (schema > db.schemaVersion) {
      throw const BackupFormatException('This backup is from a newer version of Refill. Update the app first.');
    }
    try {
      return BackupData(
        schema: schema,
        tables: {
          for (final e in (json['tables'] as Map).entries)
            e.key as String: [for (final r in e.value as List) Map<String, dynamic>.from(r as Map)],
        },
      );
    } catch (_) {
      throw const BackupFormatException('This backup file is damaged.');
    }
  }

  /// Replace all user data with [data] in one transaction: on any error
  /// nothing changes.
  Future<void> replaceAll(BackupData data) async {
    if (data.rows('settings').isEmpty) {
      throw const BackupFormatException('This backup has no settings, so it cannot be restored.');
    }
    try {
      await db.transaction(() async {
        await db.delete(db.supplementLogs).go();
        await db.delete(db.intakeEntries).go();
        await db.delete(db.supplements).go();
        await db.delete(db.bottles).go();
        await db.delete(db.settingsTable).go();
        await db.delete(db.notificationLogs).go();
        await db.delete(db.reminderEvents).go();
        await db.batch((b) {
          b.insertAll(db.settingsTable, [
            for (final r in data.rows('settings')) SettingsRow.fromJson(_settingsDefaults(r)),
          ]);
          b.insertAll(db.supplements, [
            for (final r in data.rows('supplements')) SupplementRow.fromJson(_supplementDefaults(r)),
          ]);
          b.insertAll(db.intakeEntries, [for (final r in data.rows('intake_entries')) IntakeRow.fromJson(r)]);
          b.insertAll(db.supplementLogs, [for (final r in data.rows('supplement_logs')) SupplementLogRow.fromJson(r)]);
          b.insertAll(db.bottles, [for (final r in data.rows('bottles')) BottleRow.fromJson(r)]);
        });
        await _normaliseBottles(SettingsRow.fromJson(_settingsDefaults(data.rows('settings').first)));
        // Health Connect already has what this phone synced; do not resend.
        final maxId = db.intakeEntries.id.max();
        final top = await (db.selectOnly(db.intakeEntries)..addColumns([maxId])).map((r) => r.read(maxId)).getSingle();
        await db.update(db.settingsTable).write(SettingsTableCompanion(healthSyncedId: Value(top ?? 0)));
      });
    } on BackupFormatException {
      rethrow;
    } on SqliteException {
      throw const BackupFormatException('Refill is busy. Try again in a moment.');
    } catch (_) {
      throw const BackupFormatException('This backup file is damaged.');
    }
  }

  /// Exactly one active bottle, and the plan size equal to it, whatever the
  /// file said (a hand-edited backup can have none or several).
  Future<void> _normaliseBottles(SettingsRow settings) async {
    final all = await (db.select(
      db.bottles,
    )..orderBy([(t) => OrderingTerm.asc(t.sort), (t) => OrderingTerm.asc(t.id)])).get();
    if (all.isEmpty) {
      await db
          .into(db.bottles)
          .insert(BottlesCompanion.insert(name: 'My bottle', ml: settings.bottleMl, active: const Value(true)));
      return;
    }
    final active = all.where((b) => b.active).firstOrNull ?? all.first;
    await db.update(db.bottles).write(const BottlesCompanion(active: Value(false)));
    await (db.update(
      db.bottles,
    )..where((t) => t.id.equals(active.id))).write(const BottlesCompanion(active: Value(true)));
    await db.update(db.settingsTable).write(SettingsTableCompanion(bottleMl: Value(active.ml)));
  }

  /// Older backups lack v3 fields; give them their defaults.
  static Map<String, dynamic> _settingsDefaults(Map<String, dynamic> r) => {
    'onlyWhenBehind': false,
    'reminderBudget': null,
    'healthSync': false,
    'healthSyncedId': 0,
    'markHeightCm': 20,
    ...r,
  };

  static Map<String, dynamic> _supplementDefaults(Map<String, dynamic> r) => {
    'timing': SupplementTiming.any.name,
    'apartFrom': null,
    'apartHours': 2,
    ...r,
  };
}
