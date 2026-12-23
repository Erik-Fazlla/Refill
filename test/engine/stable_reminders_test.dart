import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/bottle.dart';
import 'package:refill/core/models.dart';
import 'package:refill/data/database.dart';
import 'package:refill/data/refill_repository.dart';
import 'package:refill/engine/refill_engine.dart';

import '../support/fake_scheduler.dart';

/// Whole days through the real engine, with the app opened in between.
void main() {
  late RefillDatabase db;
  late RefillRepository repo;
  late FakeScheduler scheduler;
  late DateTime now;
  late RefillEngine engine;
  final day = DateTime(2026, 12, 8);
  DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);
  const base = RefillSettings(bottleMl: 750, goalMl: 3500, wakeMinute: 420, sleepMinute: 1380);
  const everyDay = {1, 2, 3, 4, 5, 6, 7};

  setUp(() async {
    db = RefillDatabase(NativeDatabase.memory());
    repo = RefillRepository(db);
    scheduler = FakeScheduler();
    now = t(7, 0);
    engine = RefillEngine(repo: repo, scheduler: scheduler, now: () => now);
    await repo.saveSettings(base);
  });
  tearDown(() => db.close());

  /// Opens the app every [every] minutes from 07:00 to 22:00 and returns when
  /// today's reminders of the wanted kind (originals or nudges) went off.
  Future<List<DateTime>> openAllDay(int every, {bool nudges = false}) async {
    final fired = <DateTime>[];
    var pending = <DateTime>[];
    for (now = t(7, 0); !now.isAfter(t(22, 30)); now = now.add(Duration(minutes: every))) {
      fired.addAll(pending.where((at) => !at.isAfter(now)));
      await engine.replan();
      pending = [
        for (final s in scheduler.last)
          if (s.id < 1000 && s.payload.isNudge == nudges && s.payload.kind != NotificationKind.dayEnd)
            if (s.at.isAfter(now)) s.at,
      ];
    }
    return fired;
  }

  test('opening the app without drinking never moves or drops a reminder', () async {
    final planned = [for (final c in (await engine.replan())!.checkpoints) c.at];
    expect(planned, hasLength(9));
    expect(await openAllDay(7), planned);
    expect(await openAllDay(20), planned);
  });

  test('nor its nudge', () async {
    final planned = [for (final c in (await engine.replan())!.checkpoints) c.at.add(const Duration(minutes: 20))];
    expect(await openAllDay(7, nudges: true), planned);
  });

  test('nor with a daily budget', () async {
    await repo.saveSettings(base.copyWith(reminderBudget: 4));
    await engine.replan();
    final planned = [
      for (final s in scheduler.last)
        if (s.id >= 100 && s.id < 200) s.at,
    ];
    expect(planned, hasLength(4));
    expect(await openAllDay(7), planned);
  });

  test('missed reminders: the rest keep half-bottle steps and share the amount', () async {
    await repo.saveSettings(base.copyWith(goalMl: 2000));
    now = t(15, 0); // 10:13 and 12:56 missed
    final plan = (await engine.replan())!;
    expect(plan.missed.map((c) => c.at), [t(10, 13), t(12, 56)]);
    expect(plan.checkpoints.map((c) => c.at), [t(15, 39), t(18, 23), t(22, 0)]);
    expect(plan.checkpoints.map((c) => c.targetTotalMl), [750, 1125, 2000]);
  });

  test('missed all day: the last target stays within a safe pace', () async {
    now = t(21, 30);
    final plan = (await engine.replan())!;
    expect(plan.checkpoints, hasLength(1));
    final hours = plan.checkpoints.single.at.difference(plan.missed.last.at).inMinutes / 60;
    expect(plan.checkpoints.single.targetTotalMl, lessThanOrEqualTo((800 * hours).ceil()));
    expect(plan.projectedTotalMl, lessThan(3500));
  });

  test('a drink respaces the rest of the day from that moment', () async {
    now = t(8, 0);
    final before = (await engine.replan())!.checkpoints.first.at;
    await engine.answerBottle(BottleAnswer.half);
    final after = (await engine.replan())!.checkpoints.first.at;
    expect(after.isAfter(before), isTrue);
    now = t(8, 30);
    expect((await engine.replan())!.checkpoints.first.at, after);
  });

  test('first run in the afternoon plans from then, not from the morning', () async {
    now = t(15, 0);
    final plan = (await engine.startDay())!;
    expect(plan.missed, isEmpty);
    expect(await repo.consumedMl(day), 0);
    now = t(15, 10);
    expect((await engine.replan())!.checkpoints.first.at, plan.checkpoints.first.at);
  });

  test('logging water right after a pill is due keeps the pill nudge', () async {
    await repo.addSupplement(name: 'Iron', dose: '1', minuteOfDay: 480, weekdays: everyDay);
    await engine.replan();
    now = t(8, 5);
    await engine.quickAdd(250);
    final pill = scheduler.last.where((s) => s.id < 1000 && s.payload.kind == NotificationKind.supplement);
    expect(pill.map((s) => s.at), [t(8, 20)]);
    expect(pill.single.payload.isNudge, isTrue);
  });

  test('a pill waiting for a later water reminder is not lost when that moves', () async {
    await repo.addSupplement(name: 'Iron', dose: '1', minuteOfDay: 530, weekdays: everyDay); // 08:50, water 09:03
    final plan = (await engine.replan())!;
    expect(plan.supplements.single.mergedCheckpointIndex, 0);
    now = t(8, 55);
    await engine.quickAdd(250);
    expect(scheduler.last.where((s) => s.id < 1000 && s.payload.supplementIds.isNotEmpty).map((s) => s.at), [t(9, 10)]);
  });

  group('a pill joined to a water reminder', () {
    // Iron at 08:50 joins the 09:03 water reminder.
    late int iron;
    setUp(() async {
      iron = await repo.addSupplement(name: 'Iron', dose: '1', minuteOfDay: 530, weekdays: everyDay);
      now = t(8, 0);
      await engine.replan();
    });
    List<(int, DateTime, NotificationKind)> pillSpecs() => [
      for (final s in scheduler.last)
        if (s.id < 1000 && s.payload.supplementIds.contains(iron)) (s.id, s.at, s.payload.kind),
    ];

    test('stays joined when the app is opened between the two', () async {
      now = t(8, 55);
      await engine.replan();
      expect(pillSpecs(), [(100, t(9, 3), NotificationKind.merged), (400, t(9, 23), NotificationKind.merged)]);
    });

    test('stays in the nudge when the app is opened after it fired', () async {
      now = t(9, 12);
      await engine.replan();
      expect(pillSpecs(), [(499, t(9, 23), NotificationKind.merged)]);
    });

    test('leaves the nudge once taken', () async {
      now = t(9, 12);
      await engine.markSupplement(iron, SupplementStatus.taken);
      expect(pillSpecs(), isEmpty);
      expect(scheduler.last.singleWhere((s) => s.id == 499).payload.kind, NotificationKind.checkpoint);
    });

    test('Later: no replan brings the nudge back', () async {
      final fired = scheduler.last.singleWhere((s) => s.id == 100).payload;
      now = t(9, 4);
      await engine.recordLater(fired);
      now = t(9, 20);
      await engine.replan();
      expect(scheduler.last.where((s) => s.id == 499), isEmpty);
      expect(scheduler.last.where((s) => s.id == 100), isNotEmpty);
    });
  });

  test('a taken pill gets no nudge', () async {
    final id = await repo.addSupplement(name: 'Iron', dose: '1', minuteOfDay: 480, weekdays: everyDay);
    now = t(8, 5);
    await engine.markSupplement(id, SupplementStatus.taken);
    expect(scheduler.last.where((s) => s.id < 1000 && s.payload.supplementIds.isNotEmpty), isEmpty);
  });
}
