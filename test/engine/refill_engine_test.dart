import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/bottle.dart';
import 'package:refill/core/models.dart';
import 'package:refill/data/database.dart';
import 'package:refill/data/refill_repository.dart';
import 'package:refill/engine/action_runner.dart';
import 'package:refill/engine/refill_engine.dart';
import 'package:refill/notify/reminder_specs.dart';

import '../support/fake_scheduler.dart';

void main() {
  late RefillDatabase db;
  late RefillRepository repo;
  late FakeScheduler scheduler;
  late DateTime now;
  late RefillEngine engine;
  final day = DateTime(2026, 12, 8);
  final nextDay = DateTime(2026, 12, 9);
  DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);
  const base = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);

  ReminderPayload payload({
    NotificationKind kind = NotificationKind.checkpoint,
    DateTime? forDay,
    List<int> sups = const [],
  }) => ReminderPayload(
    kind: kind,
    dayKey: (forDay ?? day).year * 10000 + (forDay ?? day).month * 100 + (forDay ?? day).day,
    ref: 0,
    scheduledAt: t(10, 13),
    supplementIds: sups,
  );

  setUp(() async {
    db = RefillDatabase(NativeDatabase.memory());
    repo = RefillRepository(db);
    scheduler = FakeScheduler();
    now = t(7, 0);
    engine = RefillEngine(repo: repo, scheduler: scheduler, now: () => now);
    await repo.saveSettings(base);
  });
  tearDown(() => db.close());

  test('no settings: no plan, scheduler untouched', () async {
    final fresh = RefillDatabase(NativeDatabase.memory());
    final e = RefillEngine(repo: RefillRepository(fresh), scheduler: scheduler, now: () => now);
    expect(await e.replan(), isNull);
    expect(await e.snapshot(), isNull);
    expect(scheduler.applied, isEmpty);
    await fresh.close();
  });

  test('replan schedules today and tomorrow', () async {
    final plan = (await engine.replan())!;
    expect(plan.checkpoints, hasLength(5));
    expect(scheduler.lastIds, containsAll([100, 104, 400, 900, 1100, 1104, 1900, 2100, 2900]));
  });

  test('reminders disabled: nothing scheduled', () async {
    await repo.saveSettings(base.copyWith(remindersEnabled: false));
    await engine.replan();
    expect(scheduler.last, isEmpty);
  });

  test('paused today: only tomorrow scheduled', () async {
    await repo.saveSettings(base.copyWith(quietUntil: DateTime(2026, 12, 9, 7, 30)));
    await engine.replan();
    expect(scheduler.lastIds, everyElement(greaterThanOrEqualTo(1000)));
    expect(scheduler.lastIds, isNotEmpty);
  });

  test('half answer logs, lowers level, and replans from now', () async {
    now = t(10, 15);
    final plan = (await engine.answerBottle(BottleAnswer.half))!;
    expect(await repo.consumedMl(day), 375);
    expect(await repo.bottleLevel(day), 0.5);
    expect(plan.checkpoints.first.at.isAfter(now), isTrue);
    expect(plan.checkpoints.last.targetTotalMl, 2000);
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
    final plan = (await engine.quickAdd(250))!;
    expect(await repo.consumedMl(day), 250);
    expect(await repo.bottleLevel(day), 1.0);
    expect(plan.checkpoints.last.targetTotalMl, 2000);
  });

  test('day-end level corrects the log', () async {
    now = t(22, 35);
    await engine.dayEndLevel(0.25);
    expect(await repo.consumedMl(day), 563);
    expect(await repo.bottleLevel(day), 0.25);
  });

  test('marking a supplement taken removes it from the plan', () async {
    final id = await repo.addSupplement(
      name: 'Vitamin D',
      dose: '1000 IU',
      minuteOfDay: 480,
      weekdays: {1, 2, 3, 4, 5, 6, 7},
    );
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

  test('reaching the goal empties the water plan and celebrates once', () async {
    now = t(20, 0);
    await engine.quickAdd(1900);
    expect(scheduler.goalReachedShown, 0);
    final plan = (await engine.quickAdd(200))!;
    expect(plan.goalReached, isTrue);
    expect(plan.checkpoints, isEmpty);
    expect(scheduler.goalReachedShown, 1);
    await engine.quickAdd(100);
    expect(scheduler.goalReachedShown, 1);
  });

  test('late day-end answer next morning is logged to the day it asked about', () async {
    now = DateTime(2026, 12, 9, 7, 10);
    await engine.dayEndLevel(0.25, logicalDay: day);
    expect(await repo.consumedMl(day), 563);
    expect(await repo.consumedMl(nextDay), 0);
  });

  test('late supplement tap is logged to the day it asked about', () async {
    final id = await repo.addSupplement(
      name: 'Magnesium',
      dose: '200 mg',
      minuteOfDay: 1320,
      weekdays: {1, 2, 3, 4, 5, 6, 7},
    );
    now = DateTime(2026, 12, 9, 7, 10);
    await engine.markSupplement(id, SupplementStatus.taken, logicalDay: day);
    expect(await repo.doneSupplementIds(day), {id});
    expect(await repo.doneSupplementIds(nextDay), isEmpty);
  });

  group('handleAction', () {
    test('emptied logs once even if tapped twice', () async {
      now = t(10, 20);
      await engine.handleAction(payload(), ReminderAction.emptied);
      await engine.handleAction(payload(), ReminderAction.emptied);
      expect(await repo.consumedMl(day), 750);
    });

    test('stale notification after an in-app answer does not log twice', () async {
      now = t(10, 20);
      await engine.answerBottle(BottleAnswer.empty);
      now = t(10, 40);
      await engine.handleAction(payload(), ReminderAction.emptied);
      expect(await repo.consumedMl(day), 750);
    });

    test('supplement already marked in the app is not logged again', () async {
      final a = await repo.addSupplement(name: 'A', dose: '1', minuteOfDay: 600, weekdays: {1, 2, 3, 4, 5, 6, 7});
      now = t(10, 20);
      await engine.markSupplement(a, SupplementStatus.taken);
      await engine.handleAction(payload(kind: NotificationKind.supplement, sups: [a]), ReminderAction.taken);
      expect(await db.select(db.supplementLogs).get(), hasLength(1));
    });

    test('answer for yesterday lands on yesterday', () async {
      now = DateTime(2026, 12, 9, 8, 0);
      await engine.handleAction(payload(), ReminderAction.half);
      expect(await repo.consumedMl(day), 375);
      expect(await repo.consumedMl(nextDay), 0);
    });

    test('taken on a merged reminder marks every supplement in it', () async {
      final a = await repo.addSupplement(name: 'A', dose: '1', minuteOfDay: 600, weekdays: {1, 2, 3, 4, 5, 6, 7});
      final b = await repo.addSupplement(name: 'B', dose: '1', minuteOfDay: 600, weekdays: {1, 2, 3, 4, 5, 6, 7});
      now = t(10, 20);
      await engine.handleAction(payload(kind: NotificationKind.merged, sups: [a, b]), ReminderAction.taken);
      expect(await repo.doneSupplementIds(day), {a, b});
      expect(await repo.consumedMl(day), 0);
    });

    test('skip marks the supplement skipped', () async {
      final a = await repo.addSupplement(name: 'A', dose: '1', minuteOfDay: 480, weekdays: {1, 2, 3, 4, 5, 6, 7});
      now = t(8, 5);
      await engine.handleAction(payload(kind: NotificationKind.supplement, sups: [a]), ReminderAction.skip);
      expect(await repo.doneSupplementIds(day), {a});
    });

    test('later is ignored by the engine (the scheduler snoozes)', () async {
      await engine.handleAction(payload(), ReminderAction.later);
      expect(await repo.consumedMl(day), 0);
      expect(scheduler.applied, isEmpty);
    });

    test('retry after a scheduler failure writes once and still replans', () async {
      now = t(10, 20);
      scheduler.failNextApply = true;
      await runActionWithRetry(engine, payload(), ReminderAction.emptied);
      expect(await repo.consumedMl(day), 750);
      expect(scheduler.applied, hasLength(1));
    });
  });

  test('snapshot lists today\'s supplements in time order with done flags', () async {
    final late = await repo.addSupplement(name: 'Late', dose: '1', minuteOfDay: 1260, weekdays: {1, 2, 3, 4, 5, 6, 7});
    final early = await repo.addSupplement(name: 'Early', dose: '1', minuteOfDay: 480, weekdays: {1, 2, 3, 4, 5, 6, 7});
    await repo.addSupplement(name: 'Monday only', dose: '1', minuteOfDay: 540, weekdays: {1});
    await repo.logSupplement(supplementId: early, logicalDay: day, status: SupplementStatus.taken, at: t(8, 1));
    final snap = (await engine.snapshot())!;
    expect(snap.supplements.map((s) => s.spec.id), [early, late]);
    expect(snap.supplements.map((s) => s.done), [true, false]);
    expect(snap.consumedMl, 0);
    expect(snap.bottleLevel, 1.0);
  });

  group('pill stock', () {
    Future<int> addSup(int? stock, {int warnAt = 7}) => repo.addSupplement(
      name: 'Vitamin D',
      dose: '1',
      minuteOfDay: 540,
      weekdays: {1, 2, 3, 4, 5, 6, 7},
      stock: stock,
      warnAt: warnAt,
    );
    Future<int?> stockOf(int id) async => (await repo.supplementById(id))!.stock;

    test('taken from the notification counts down once, even tapped twice', () async {
      final id = await addSup(20);
      await engine.handleAction(payload(kind: NotificationKind.supplement, sups: [id]), ReminderAction.taken);
      await engine.handleAction(payload(kind: NotificationKind.supplement, sups: [id]), ReminderAction.taken);
      expect(await stockOf(id), 19);
    });

    test('crossing the warning shows one alert', () async {
      final id = await addSup(8);
      await engine.markSupplement(id, SupplementStatus.taken);
      expect(await stockOf(id), 7);
      expect(scheduler.stockAlerts, ['Vitamin D: 7']);
    });

    test('marking taken twice in the app counts once', () async {
      final id = await addSup(20);
      await engine.markSupplement(id, SupplementStatus.taken);
      await engine.markSupplement(id, SupplementStatus.taken);
      expect(await stockOf(id), 19);
    });

    test('stock follows status changes: skipped then taken, taken then skipped', () async {
      final id = await addSup(20);
      await engine.markSupplement(id, SupplementStatus.skipped);
      expect(await stockOf(id), 20);
      await engine.markSupplement(id, SupplementStatus.taken);
      expect(await stockOf(id), 19);
      await engine.markSupplement(id, SupplementStatus.skipped);
      expect(await stockOf(id), 20);
    });

    test('skip and untracked supplements leave stock alone', () async {
      final tracked = await addSup(20);
      final untracked = await addSup(null);
      await engine.handleAction(payload(kind: NotificationKind.supplement, sups: [tracked]), ReminderAction.skip);
      await engine.markSupplement(untracked, SupplementStatus.taken);
      expect(await stockOf(tracked), 20);
      expect(await stockOf(untracked), isNull);
      expect(scheduler.stockAlerts, isEmpty);
    });
  });

  group('bottles', () {
    test('saving settings creates "My bottle" and keeps its size in sync', () async {
      expect((await repo.bottles()).map((b) => (b.name, b.ml, b.active)), [('My bottle', 750, true)]);
      await repo.saveSettings(base.copyWith(bottleMl: 600));
      expect((await repo.bottles()).single.ml, 600);
    });

    test('switching starts the new bottle full and plans with its size', () async {
      now = t(10, 0);
      await engine.answerBottle(BottleAnswer.half);
      expect((await engine.snapshot())!.bottleLevel, 0.5);
      final big = await repo.addBottle(name: 'Home', ml: 1000);

      final plan = (await engine.switchBottle(big))!;
      final snap = (await engine.snapshot())!;
      expect(snap.bottleLevel, 1.0);
      expect(snap.settings.bottleMl, 1000);
      expect(snap.activeBottle!.name, 'Home');
      expect(snap.consumedMl, 375); // the switch itself logs nothing
      expect(plan.checkpoints.first.targetLevel, closeTo(0.5, 0.001)); // half of 1000 ml
    });

    test('resizing the active bottle changes the plan size; others do not', () async {
      final mine = (await repo.bottles()).single.id;
      final other = await repo.addBottle(name: 'Work', ml: 500);
      await repo.updateBottle(id: other, name: 'Work', ml: 550);
      expect((await repo.loadSettings())!.bottleMl, 750);
      await repo.updateBottle(id: mine, name: 'Mine', ml: 800);
      expect((await repo.loadSettings())!.bottleMl, 800);
    });

    test('the active or the last bottle cannot be deleted', () async {
      final mine = (await repo.bottles()).single.id;
      expect(await repo.deleteBottle(mine), isFalse);
      final other = await repo.addBottle(name: 'Work', ml: 500);
      expect(await repo.deleteBottle(mine), isFalse);
      expect(await repo.deleteBottle(other), isTrue);
      expect(await repo.bottles(), hasLength(1));
    });
  });

  test('fired reminders are counted; the budget and skipped count use them', () async {
    await repo.saveSettings(base.copyWith(reminderBudget: 3));
    await engine.replan(); // 07:00: 5 checkpoints, budget 3 → 3 water reminders today
    expect(scheduler.lastIds.where((id) => id >= 100 && id < 200), hasLength(3));

    now = t(16, 0); // the 10:13-ish and 12:56-ish ones have fired by now
    final snap = (await engine.snapshot())!;
    final fired = await repo.shownReminders(day);
    expect(fired, greaterThan(0));
    // A fixed schedule would have sent 3 by 16:00.
    expect(snap.skippedToday, 3 - fired);
    // Fewer than 3 left for today.
    expect(snap.notifying.length, lessThanOrEqualTo(3 - fired));
  });

  test('quiet mode drops reminders the user is ahead of', () async {
    await repo.saveSettings(base.copyWith(onlyWhenBehind: true));
    now = t(10, 0);
    await repo.addIntake(logicalDay: day, at: t(9, 0), ml: 1125, source: IntakeSource.quick);
    final snap = (await engine.snapshot())!;
    expect(snap.plan.checkpoints, hasLength(2));
    expect(snap.notifying, {1});
    await engine.replan();
    expect(scheduler.lastIds.where((id) => id >= 100 && id < 200), [101]);
  });
}
