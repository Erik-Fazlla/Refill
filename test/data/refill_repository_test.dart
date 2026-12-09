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
    await repo.saveSettings(
      const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380, snoozeMinutes: 15),
    );
    final s = (await repo.loadSettings())!;
    expect([s.bottleMl, s.goalMl, s.wakeMinute, s.sleepMinute, s.snoozeMinutes], [750, 2000, 420, 1380, 15]);

    await repo.saveSettings(const RefillSettings(bottleMl: 1000, goalMl: 2500, wakeMinute: 420, sleepMinute: 1380));
    expect((await repo.loadSettings())!.bottleMl, 1000);
  });

  test('consumed sums only the given logical day', () async {
    await repo.addIntake(
      logicalDay: day,
      at: DateTime(2026, 12, 8, 9),
      ml: 375,
      source: IntakeSource.bottle,
      bottleLevelAfter: 0.5,
    );
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 10), ml: 250, source: IntakeSource.quick);
    await repo.addIntake(logicalDay: nextDay, at: DateTime(2026, 12, 9, 9), ml: 500, source: IntakeSource.quick);
    expect(await repo.consumedMl(day), 625);
    expect(await repo.consumedMl(nextDay), 500);
  });

  test('bottle level: 1.0 when unknown, else latest known level', () async {
    expect(await repo.bottleLevel(day), 1.0);
    await repo.addIntake(
      logicalDay: day,
      at: DateTime(2026, 12, 8, 9),
      ml: 375,
      source: IntakeSource.bottle,
      bottleLevelAfter: 0.5,
    );
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 10), ml: 250, source: IntakeSource.quick);
    expect(await repo.bottleLevel(day), 0.5);
    await repo.addIntake(
      logicalDay: day,
      at: DateTime(2026, 12, 8, 11),
      ml: 375,
      source: IntakeSource.bottle,
      bottleLevelAfter: 1.0,
    );
    expect(await repo.bottleLevel(day), 1.0);
    expect(await repo.bottleLevel(nextDay), 1.0);
  });

  test('supplements: active list and done-today ids', () async {
    final vitD = await repo.addSupplement(
      name: 'Vitamin D',
      dose: '1000 IU',
      minuteOfDay: 540,
      weekdays: {1, 2, 3, 4, 5, 6, 7},
    );
    final mag = await repo.addSupplement(name: 'Magnesium', dose: '200 mg', minuteOfDay: 1260, weekdays: {1, 3, 5});
    final list = await repo.activeSupplements();
    expect(list.map((s) => s.name), ['Vitamin D', 'Magnesium']);
    expect(list.last.weekdays, {1, 3, 5});

    await repo.setSupplementActive(mag, active: false);
    expect((await repo.activeSupplements()).map((s) => s.id), [vitD]);

    await repo.logSupplement(
      supplementId: vitD,
      logicalDay: day,
      status: SupplementStatus.taken,
      at: DateTime(2026, 12, 8, 9),
    );
    expect(await repo.doneSupplementIds(day), {vitD});
    expect(await repo.doneSupplementIds(nextDay), isEmpty);
  });

  test('settings flags round-trip', () async {
    final quiet = DateTime(2026, 12, 9, 7, 30);
    await repo.saveSettings(
      RefillSettings(
        bottleMl: 750,
        goalMl: 2000,
        wakeMinute: 420,
        sleepMinute: 1380,
        remindersEnabled: false,
        quietUntil: quiet,
      ),
    );
    final s = (await repo.loadSettings())!;
    expect(s.remindersEnabled, isFalse);
    expect(s.quietUntil, quiet);
    await repo.saveSettings(s.copyWith(remindersEnabled: true, clearQuiet: true));
    final s2 = (await repo.loadSettings())!;
    expect(s2.remindersEnabled, isTrue);
    expect(s2.quietUntil, isNull);
  });

  test('claimAnswer succeeds once per notification', () async {
    final at = DateTime(2026, 12, 8, 10, 13);
    final now = DateTime(2026, 12, 8, 10, 20);
    expect(await repo.claimAnswer(kind: NotificationKind.checkpoint, refId: 0, scheduledAt: at, at: now), isTrue);
    expect(await repo.claimAnswer(kind: NotificationKind.checkpoint, refId: 0, scheduledAt: at, at: now), isFalse);
    expect(await repo.claimAnswer(kind: NotificationKind.checkpoint, refId: 1, scheduledAt: at, at: now), isTrue);
  });

  test('transaction rolls back on error', () async {
    await expectLater(
      repo.transaction(() async {
        await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 9), ml: 300, source: IntakeSource.quick);
        throw StateError('boom');
      }),
      throwsStateError,
    );
    expect(await repo.consumedMl(day), 0);
  });

  test('dailyTotals groups by logical day within range', () async {
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 9), ml: 300, source: IntakeSource.quick);
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 10), ml: 200, source: IntakeSource.quick);
    await repo.addIntake(logicalDay: nextDay, at: DateTime(2026, 12, 9, 9), ml: 100, source: IntakeSource.quick);
    await repo.addIntake(
      logicalDay: DateTime(2026, 12, 1),
      at: DateTime(2026, 12, 1, 9),
      ml: 999,
      source: IntakeSource.quick,
    );
    expect(await repo.dailyTotals(DateTime(2026, 12, 2), nextDay), {20261208: 500, 20261209: 100});
  });

  test('updateSupplement changes fields', () async {
    final id = await repo.addSupplement(name: 'Vit D', dose: '1', minuteOfDay: 540, weekdays: {1});
    await repo.updateSupplement(id: id, name: 'Vitamin D', dose: '1000 IU', minuteOfDay: 600, weekdays: {1, 2});
    final s = (await repo.activeSupplements()).single;
    expect([s.name, s.dose, s.minuteOfDay], ['Vitamin D', '1000 IU', 600]);
    expect(s.weekdays, {1, 2});
  });
}
