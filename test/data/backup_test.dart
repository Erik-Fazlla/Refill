import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/data/backup.dart';
import 'package:refill/data/database.dart';
import 'package:refill/data/refill_repository.dart';

void main() {
  late RefillDatabase db;
  late RefillRepository repo;
  final day = DateTime(2026, 12, 8);
  const settings = RefillSettings(bottleMl: 650, goalMl: 2200, wakeMinute: 420, sleepMinute: 1380);

  Future<void> seed(RefillRepository r) async {
    await r.saveSettings(settings);
    await r.addIntake(
      logicalDay: day,
      at: DateTime(2026, 12, 8, 9),
      ml: 325,
      source: IntakeSource.bottle,
      bottleLevelAfter: 0.5,
    );
    await r.addIntake(
      logicalDay: DateTime(2026, 12, 9),
      at: DateTime(2026, 12, 9, 9),
      ml: 250,
      source: IntakeSource.quick,
    );
    final sup = await r.addSupplement(name: 'Iron', dose: '1', minuteOfDay: 600, weekdays: {1, 3, 5}, stock: 12);
    await r.logSupplement(
      supplementId: sup,
      logicalDay: day,
      status: SupplementStatus.taken,
      at: DateTime(2026, 12, 8, 10),
    );
  }

  setUp(() async {
    db = RefillDatabase(NativeDatabase.memory());
    repo = RefillRepository(db);
  });
  tearDown(() => db.close());

  test('export then import into an empty database gives the same data', () async {
    await seed(repo);
    final text = await repo.backup.export(DateTime(2026, 12, 9, 12));

    final other = RefillDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    final otherRepo = RefillRepository(other);
    final data = otherRepo.backup.decode(text);
    expect(data.intakeCount, 2);
    expect(data.range, (day, DateTime(2026, 12, 9)));
    await otherRepo.backup.replaceAll(data);

    expect((await otherRepo.loadSettings())!.goalMl, 2200);
    expect(await otherRepo.consumedMl(day), 325);
    expect(await otherRepo.bottleLevel(day), 0.5);
    final sup = (await otherRepo.activeSupplements()).single;
    expect(
      [sup.name, sup.stock, sup.weekdays],
      [
        'Iron',
        12,
        {1, 3, 5},
      ],
    );
    expect(await otherRepo.doneSupplementIds(day), {sup.id});
    expect((await other.select(other.bottles).getSingle()).ml, 650);
  });

  test('import replaces what was there', () async {
    await seed(repo);
    final text = await repo.backup.export(DateTime(2026, 12, 9));
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 20), ml: 999, source: IntakeSource.quick);
    await repo.backup.replaceAll(repo.backup.decode(text));
    expect(await repo.consumedMl(day), 325);
  });

  test('rejects broken JSON, other apps and newer schemas', () {
    expect(() => repo.backup.decode('{nope'), throwsA(isA<BackupFormatException>()));
    expect(
      () => repo.backup.decode(jsonEncode({'app': 'other', 'schema': 1, 'tables': {}})),
      throwsA(isA<BackupFormatException>()),
    );
    expect(
      () => repo.backup.decode(jsonEncode({'app': 'refill', 'schema': 99, 'tables': {}})),
      throwsA(isA<BackupFormatException>().having((e) => e.message, 'message', contains('newer version'))),
    );
  });

  test('a damaged backup changes nothing', () async {
    await seed(repo);
    final bad = repo.backup.decode(
      jsonEncode({
        'app': 'refill',
        'schema': 2,
        'tables': {
          'settings': [
            {
              'id': 1,
              'bottleMl': 500,
              'goalMl': 1000,
              'wakeMinute': 400,
              'sleepMinute': 1300,
              'snoozeMinutes': 30,
              'weightKg': null,
              'unit': 'ml',
              'remindersEnabled': true,
              'quietUntil': null,
            },
          ],
          'intake_entries': [
            {'id': 1, 'logicalDay': 'not a number'},
          ],
        },
      }),
    );
    await expectLater(repo.backup.replaceAll(bad), throwsA(isA<BackupFormatException>()));
    expect((await repo.loadSettings())!.goalMl, 2200);
    expect(await repo.consumedMl(day), 325);
  });

  test('restore keeps exactly one active bottle and syncs the plan size', () async {
    await seed(repo);
    await repo.addBottle(name: 'Work', ml: 500);
    final json = jsonDecode(await repo.backup.export(DateTime(2026, 12, 9))) as Map<String, dynamic>;
    for (final b in (json['tables']['bottles'] as List)) {
      (b as Map)['active'] = true; // hand-edited: both active
    }
    await repo.backup.replaceAll(repo.backup.decode(jsonEncode(json)));
    final bottles = await repo.bottles();
    expect(bottles.where((b) => b.active), hasLength(1));
    expect((await repo.loadSettings())!.bottleMl, bottles.firstWhere((b) => b.active).ml);
  });

  test('a v2 backup without the v3 fields restores with defaults', () async {
    await seed(repo);
    final json = jsonDecode(await repo.backup.export(DateTime(2026, 12, 9))) as Map<String, dynamic>;
    json['schema'] = 2;
    for (final r in json['tables']['settings'] as List) {
      for (final k in ['onlyWhenBehind', 'reminderBudget', 'healthSync', 'healthSyncedId', 'markHeightCm']) {
        (r as Map).remove(k);
      }
    }
    for (final r in json['tables']['supplements'] as List) {
      for (final k in ['timing', 'apartFrom', 'apartHours']) {
        (r as Map).remove(k);
      }
    }
    await repo.backup.replaceAll(repo.backup.decode(jsonEncode(json)));
    final s = (await repo.loadSettings())!;
    expect([s.onlyWhenBehind, s.reminderBudget, s.healthSync, s.markHeightCm], [false, null, false, 20]);
    expect((await repo.activeSupplements()).single.timing, SupplementTiming.any);
    // Restored entries count as already sent to Health Connect.
    expect(await repo.healthSyncedId(), await repo.maxIntakeId());
    expect(await repo.healthSyncedId(), greaterThan(0));
  });
}
