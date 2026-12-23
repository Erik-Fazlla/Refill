import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/bottle.dart';
import 'package:refill/core/models.dart';
import 'package:refill/data/database.dart';
import 'package:refill/data/refill_repository.dart';
import 'package:refill/engine/refill_engine.dart';
import 'package:refill/notify/reminder_specs.dart';
import 'package:refill/widget/widget_taps.dart';

import '../support/fake_scheduler.dart';

class FakeQueue implements WidgetTapQueue {
  FakeQueue(this.taps);

  List<String> taps;
  var crashBeforeDone = false;

  @override
  Future<List<String>> pending() async => [...taps];

  @override
  Future<void> done(List<String> logged) async {
    if (crashBeforeDone) throw StateError('process killed');
    taps = [
      for (final t in taps)
        if (!logged.contains(t)) t,
    ];
  }
}

class _BrokenScheduler extends FakeScheduler {
  @override
  Future<void> apply(List<ReminderSpec> specs) async => throw StateError('plugin failed');
}

void main() {
  late RefillDatabase db;
  late RefillRepository repo;
  late FakeScheduler scheduler;
  late RefillEngine engine;
  final day = DateTime(2026, 12, 8);
  var now = DateTime(2026, 12, 8, 10);
  String tap(DateTime at, String action) => '${at.millisecondsSinceEpoch}|$action';

  setUp(() async {
    db = RefillDatabase(NativeDatabase.memory());
    repo = RefillRepository(db);
    scheduler = FakeScheduler();
    now = DateTime(2026, 12, 8, 10);
    engine = RefillEngine(repo: repo, scheduler: scheduler, now: () => now);
    await repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380));
  });
  tearDown(() => db.close());

  test('every queued tap is logged and leaves the queue', () async {
    // Two taps in the same second both count.
    final q = FakeQueue([
      tap(now, 'glass'),
      tap(now.add(const Duration(milliseconds: 300)), 'glass'),
      tap(now.add(const Duration(seconds: 2)), 'emptied'),
    ]);
    await logWidgetTaps(engine, queue: q);
    expect(await repo.consumedMl(day), 1250);
    expect(q.taps, isEmpty);
    expect(scheduler.applied, hasLength(1));
  });

  test('killed after logging but before leaving the queue: logged once', () async {
    final q = FakeQueue([tap(now, 'glass')])..crashBeforeDone = true;
    await expectLater(logWidgetTaps(engine, queue: q), throwsStateError);
    q.crashBeforeDone = false;
    await logWidgetTaps(engine, queue: q);
    expect(await repo.consumedMl(day), 250);
    expect(q.taps, isEmpty);
  });

  test('a failed reschedule is retried without logging twice', () async {
    scheduler.failNextApply = true;
    final q = FakeQueue([tap(now, 'emptied')]);
    await logWidgetTaps(engine, queue: q);
    expect(await repo.consumedMl(day), 750);
    expect(q.taps, isEmpty);
  });

  test('a late tap uses the bottle level it was made at', () async {
    now = DateTime(2026, 12, 8, 10, 30);
    await engine.answerBottle(BottleAnswer.half);
    final before = await repo.consumedMl(day);
    now = DateTime(2026, 12, 8, 10, 45);
    await logWidgetTaps(engine, queue: FakeQueue([tap(DateTime(2026, 12, 8, 10), 'emptied')]));
    expect(await repo.consumedMl(day), before + 750);
    expect(await repo.bottleLevel(day), 0.5);
  });

  test('taps leave the queue even if rescheduling never works', () async {
    final broken = RefillEngine(repo: repo, scheduler: _BrokenScheduler(), now: () => now);
    final q = FakeQueue([tap(now, 'glass')]);
    await logWidgetTaps(broken, queue: q);
    expect(await repo.consumedMl(day), 250);
    expect(q.taps, isEmpty);
  });

  test('a tap logged late counts for the day and time it was made', () async {
    final tapped = DateTime(2026, 12, 8, 22, 50);
    now = DateTime(2026, 12, 9, 8);
    await logWidgetTaps(engine, queue: FakeQueue([tap(tapped, 'glass')]));
    expect(await repo.consumedMl(day), 250);
    expect(await repo.consumedMl(DateTime(2026, 12, 9)), 0);
    expect(await repo.lastIntakeAt(day), tapped);
  });
}
