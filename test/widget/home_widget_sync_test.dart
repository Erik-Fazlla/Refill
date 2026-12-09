import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/data/database.dart';
import 'package:refill/data/refill_repository.dart';
import 'package:refill/engine/refill_engine.dart';
import 'package:refill/widget/home_widget_sync.dart';

import '../support/fake_scheduler.dart';

void main() {
  late RefillDatabase db;
  late RefillRepository repo;
  late DateTime now;
  late RefillEngine engine;
  final pushed = <TodaySnapshot>[];

  setUp(() async {
    db = RefillDatabase(NativeDatabase.memory());
    repo = RefillRepository(db);
    now = DateTime(2026, 12, 8, 10, 0);
    pushed.clear();
    engine = RefillEngine(
      repo: repo,
      scheduler: FakeScheduler(),
      now: () => now,
      onReplanned: (s) async => pushed.add(s),
    );
    await repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380));
  });
  tearDown(() => db.close());

  test('every write pushes fresh state to the widget', () async {
    await engine.quickAdd(250);
    expect(pushed.single.consumedMl, 250);
  });

  test('widget state: total, goal, progress, next checkpoint, day end', () async {
    await engine.quickAdd(500);
    final state = widgetStateFor(pushed.last);
    expect(state.total, '500');
    expect(state.goal, 'of 2000 ml');
    expect(state.progress, 25);
    expect(state.next, contains(' · '));
    expect(state.dayEndsAt, DateTime(2026, 12, 9, 7, 0));
    expect(state.toData().keys, containsAll(['total', 'goal', 'progress', 'next', 'dayEndsAt']));
  });

  test('goal reached caps progress and says so', () async {
    await engine.quickAdd(2500);
    final state = widgetStateFor(pushed.last);
    expect([state.progress, state.next], [100, 'Goal reached']);
  });

  test('a failing widget push does not break the write', () async {
    final failing = RefillEngine(
      repo: repo,
      scheduler: FakeScheduler(),
      now: () => now,
      onReplanned: (_) async => throw StateError('no widget'),
    );
    expect(await failing.quickAdd(100), isNotNull);
    expect(await repo.consumedMl(DateTime(2026, 12, 8)), 100);
  });
}
