import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/core/planner.dart';
import 'package:refill/engine/refill_engine.dart';
import 'package:refill/features/today/timeline.dart';

void main() {
  DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);
  const sup = SupplementSpec(id: 3, name: 'Vitamin D', dose: '1000 IU', minuteOfDay: 540, weekdays: {2});

  test('merges checkpoints and supplements in time order with states', () {
    final snap = TodaySnapshot(
      settings: const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380),
      logicalDay: DateTime(2026, 12, 8),
      now: t(8, 0),
      consumedMl: 0,
      bottleLevel: 1.0,
      plan: Plan(
        logicalDay: DateTime(2026, 12, 8),
        checkpoints: [
          Checkpoint(at: t(10, 13), targetTotalMl: 375, targetLevel: 0.5),
          Checkpoint(at: t(12, 56), targetTotalMl: 750, targetLevel: 0.0),
        ],
        supplements: const [],
        dayEndCheckAt: null,
        projectedTotalMl: 2000,
        goalReached: false,
      ),
      supplements: [
        TodaySupplement(spec: sup, at: t(9, 0), done: false),
        TodaySupplement(spec: sup, at: t(7, 30), done: true),
      ],
    );
    final items = buildTimeline(snap);
    expect(items.map((i) => i.label), [
      'Vitamin D · 1000 IU',
      'Vitamin D · 1000 IU',
      'Drink down to ½',
      'Finish your bottle',
    ]);
    expect(items.map((i) => i.state), [
      TimelineState.done,
      TimelineState.upcoming,
      TimelineState.next,
      TimelineState.upcoming,
    ]);
    expect(items[0].supplementId, isNull);
    expect(items[1].supplementId, 3);
  });
}
