import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/data/database.dart';

/// The v1 schema as the released app created it.
const _v1 = [
  'CREATE TABLE settings (id INTEGER NOT NULL DEFAULT 1, bottle_ml INTEGER NOT NULL, goal_ml INTEGER NOT NULL, '
      'wake_minute INTEGER NOT NULL, sleep_minute INTEGER NOT NULL, snooze_minutes INTEGER NOT NULL DEFAULT 30, '
      'weight_kg INTEGER NULL, unit TEXT NOT NULL DEFAULT \'ml\', reminders_enabled INTEGER NOT NULL DEFAULT 1, '
      'quiet_until INTEGER NULL, PRIMARY KEY (id))',
  'CREATE TABLE intake_entries (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, logical_day INTEGER NOT NULL, '
      'at INTEGER NOT NULL, ml INTEGER NOT NULL, source TEXT NOT NULL, bottle_level_after REAL NULL)',
  'CREATE TABLE supplements (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, dose TEXT NOT NULL, '
      'minute_of_day INTEGER NOT NULL, weekdays_mask INTEGER NOT NULL, active INTEGER NOT NULL DEFAULT 1)',
  'CREATE TABLE supplement_logs (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, supplement_id INTEGER NOT NULL '
      'REFERENCES supplements (id), logical_day INTEGER NOT NULL, status TEXT NOT NULL, at INTEGER NOT NULL)',
  'CREATE TABLE notification_logs (id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT, kind TEXT NOT NULL, '
      'ref_id INTEGER NULL, scheduled_at INTEGER NOT NULL, answered_at INTEGER NULL, nudged INTEGER NOT NULL DEFAULT 0)',
  "INSERT INTO settings (bottle_ml, goal_ml, wake_minute, sleep_minute) VALUES (650, 2000, 420, 1380)",
  "INSERT INTO supplements (name, dose, minute_of_day, weekdays_mask) VALUES ('Vitamin D', '1000 IU', 540, 127)",
  'PRAGMA user_version = 1',
];

void main() {
  test('v1 database upgrades to v3 keeping data and creating the bottle', () async {
    final db = RefillDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          for (final sql in _v1) {
            raw.execute(sql);
          }
        },
      ),
    );
    addTearDown(db.close);

    final sup = await db.select(db.supplements).getSingle();
    expect(sup.name, 'Vitamin D');
    expect(sup.stock, isNull);
    expect(sup.warnAt, 7);
    expect(sup.pillsPerDose, 1);

    final bottle = await db.select(db.bottles).getSingle();
    expect([bottle.name, bottle.ml, bottle.active], ['My bottle', 650, true]);
    expect(sup.timing, SupplementTiming.any);
    expect(sup.apartFrom, isNull);
    final settings = await db.select(db.settingsTable).getSingle();
    expect(
      [settings.onlyWhenBehind, settings.reminderBudget, settings.healthSync, settings.markHeightCm],
      [false, null, false, 20],
    );
    expect(await db.select(db.reminderEvents).get(), isEmpty);
    expect(await db.customSelect('PRAGMA user_version').map((r) => r.read<int>('user_version')).getSingle(), 3);
  });

  test('fresh database starts at v3 with no bottles', () async {
    final db = RefillDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    expect(await db.select(db.bottles).get(), isEmpty);
  });
}
