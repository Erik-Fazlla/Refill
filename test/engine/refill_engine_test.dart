import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/bottle.dart';
import 'package:refill/core/models.dart';
import 'package:refill/data/database.dart';
import 'package:refill/data/refill_repository.dart';
import 'package:refill/engine/refill_engine.dart';

import '../support/fake_scheduler.dart';

void main() {
  late RefillDatabase db;
  late RefillRepository repo;
  late FakeScheduler scheduler;
  late DateTime now;
  late RefillEngine engine;
  final day = DateTime(2026, 12, 8);
  DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);

  setUp(() async {
    db = RefillDatabase(NativeDatabase.memory());
    repo = RefillRepository(db);
    scheduler = FakeScheduler();
    now = t(7, 0);
    engine = RefillEngine(repo: repo, scheduler: scheduler, now: () => now);
    await repo.saveSettings(const RefillSettings(
        bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380));
  });
  tearDown(() => db.close());

  test('no settings: no plan, scheduler untouched', () async {
    final fresh = RefillDatabase(NativeDatabase.memory());
    final e = RefillEngine(repo: RefillRepository(fresh), scheduler: scheduler, now: () => now);
    expect(await e.replan(), isNull);
    expect(scheduler.applied, isEmpty);
    await fresh.close();
  });

  test('replan on a fresh day schedules the full plan', () async {
    final plan = (await engine.replan())!;
    expect(plan.checkpoints, hasLength(5));
    expect(scheduler.applied, hasLength(1));
  });

  test('half answer logs, lowers level, and replans from now', () async {
    now = t(10, 15);
    final plan = (await engine.answerBottle(BottleAnswer.half))!;
    expect(await repo.consumedMl(day), 375);
    expect(await repo.bottleLevel(day), 0.5);
    expect(plan.checkpoints.first.at.isAfter(now), isTrue);
    expect(plan.checkpoints.last.targetTotalMl, 2000);
    expect(scheduler.applied, hasLength(1));
  });

  test('empty answer logs what was left and assumes a refill', () async {
    now = t(10, 15);
    await engine.answerBottle(BottleAnswer.half);
    now = t(13, 0);
    await engine.answerBottle(BottleAnswer.empty);
    expect(await repo.consumedMl(day), 750);
    expect(await repo.bottleLevel(day), 1.0);
  });

  test('later writes nothing and does not replan', () async {
    expect(await engine.answerBottle(BottleAnswer.later), isNull);
    expect(await repo.consumedMl(day), 0);
    expect(scheduler.applied, isEmpty);
  });

  test('quick-add counts toward the goal but leaves the bottle level', () async {
    now = t(9, 0);
    await engine.quickAdd(250);
    expect(await repo.consumedMl(day), 250);
    expect(await repo.bottleLevel(day), 1.0);
    expect(scheduler.last.checkpoints.last.targetTotalMl, 2000);
  });

  test('day-end level corrects the log', () async {
    now = t(22, 35);
    await engine.dayEndLevel(0.25);
    expect(await repo.consumedMl(day), 563);
    expect(await repo.bottleLevel(day), 0.25);
  });

  test('marking a supplement taken removes it from the plan', () async {
    final id = await repo.addSupplement(
        name: 'Vitamin D', dose: '1000 IU', minuteOfDay: 480, weekdays: {1, 2, 3, 4, 5, 6, 7});
    expect((await engine.replan())!.supplements, hasLength(1));
    final plan = (await engine.markSupplement(id, SupplementStatus.taken))!;
    expect(plan.supplements, isEmpty);
    expect(await repo.doneSupplementIds(day), {id});
  });

  test('entries after midnight count toward the previous logical day', () async {
    now = DateTime(2026, 12, 9, 0, 30);
    await engine.quickAdd(300);
    expect(await repo.consumedMl(day), 300);
  });

  test('reaching the goal empties the water plan', () async {
    now = t(20, 0);
    await engine.quickAdd(2000);
    expect(scheduler.last.goalReached, isTrue);
    expect(scheduler.last.checkpoints, isEmpty);
  });

  test('late day-end answer next morning is logged to the day it asked about', () async {
    now = DateTime(2026, 12, 9, 7, 10); // after next wake
    await engine.dayEndLevel(0.25, logicalDay: day);
    expect(await repo.consumedMl(day), 563);
    expect(await repo.consumedMl(DateTime(2026, 12, 9)), 0);
  });

  test('late supplement tap is logged to the day it asked about', () async {
    final id = await repo.addSupplement(
        name: 'Magnesium', dose: '200 mg', minuteOfDay: 1320, weekdays: {1, 2, 3, 4, 5, 6, 7});
    now = DateTime(2026, 12, 9, 7, 10);
    await engine.markSupplement(id, SupplementStatus.taken, logicalDay: day);
    expect(await repo.doneSupplementIds(day), {id});
    expect(await repo.doneSupplementIds(DateTime(2026, 12, 9)), isEmpty);
  });
}

