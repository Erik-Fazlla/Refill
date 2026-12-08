import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/data/database.dart';
import 'package:refill/data/refill_repository.dart';

void main() {
  late RefillDatabase db;
  late RefillRepository repo;
  final day = DateTime(2026, 12, 8);
  final nextDay = DateTime(2026, 12, 9);

  setUp(() {
    db = RefillDatabase(NativeDatabase.memory());
    repo = RefillRepository(db);
  });
  tearDown(() => db.close());

  test('settings: null before onboarding, round-trips after save', () async {
    expect(await repo.loadSettings(), isNull);
    await repo.saveSettings(const RefillSettings(
        bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380, snoozeMinutes: 15));
    final s = (await repo.loadSettings())!;
    expect([s.bottleMl, s.goalMl, s.wakeMinute, s.sleepMinute, s.snoozeMinutes],
        [750, 2000, 420, 1380, 15]);

    await repo.saveSettings(const RefillSettings(
        bottleMl: 1000, goalMl: 2500, wakeMinute: 420, sleepMinute: 1380));
    expect((await repo.loadSettings())!.bottleMl, 1000);
  });

  test('consumed sums only the given logical day', () async {
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 9), ml: 375, source: IntakeSource.bottle, bottleLevelAfter: 0.5);
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 10), ml: 250, source: IntakeSource.quick);
    await repo.addIntake(logicalDay: nextDay, at: DateTime(2026, 12, 9, 9), ml: 500, source: IntakeSource.quick);
    expect(await repo.consumedMl(day), 625);
    expect(await repo.consumedMl(nextDay), 500);
  });

  test('bottle level: 1.0 when unknown, else latest known level', () async {
    expect(await repo.bottleLevel(day), 1.0);
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 9), ml: 375, source: IntakeSource.bottle, bottleLevelAfter: 0.5);
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 10), ml: 250, source: IntakeSource.quick);
    expect(await repo.bottleLevel(day), 0.5);
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 11), ml: 375, source: IntakeSource.bottle, bottleLevelAfter: 1.0);
    expect(await repo.bottleLevel(day), 1.0);
    expect(await repo.bottleLevel(nextDay), 1.0);
  });

  test('supplements: active list and done-today ids', () async {
    final vitD = await repo.addSupplement(name: 'Vitamin D', dose: '1000 IU', minuteOfDay: 540, weekdays: {1, 2, 3, 4, 5, 6, 7});
    final mag = await repo.addSupplement(name: 'Magnesium', dose: '200 mg', minuteOfDay: 1260, weekdays: {1, 3, 5});
    final list = await repo.activeSupplements();
    expect(list.map((s) => s.name), ['Vitamin D', 'Magnesium']);
    expect(list.last.weekdays, {1, 3, 5});

    await repo.setSupplementActive(mag, active: false);
    expect((await repo.activeSupplements()).map((s) => s.id), [vitD]);

    await repo.logSupplement(supplementId: vitD, logicalDay: day, status: SupplementStatus.taken, at: DateTime(2026, 12, 8, 9));
    expect(await repo.doneSupplementIds(day), {vitD});
    expect(await repo.doneSupplementIds(nextDay), isEmpty);
  });
}
