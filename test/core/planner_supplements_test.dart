import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/core/planner.dart';

const settings = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);
final day = DateTime(2026, 12, 8); // Tuesday
DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);
const allDays = {1, 2, 3, 4, 5, 6, 7};

SupplementSpec sup(int id, int minute, {Set<int> days = allDays}) =>
    SupplementSpec(id: id, name: 'S$id', dose: '1', minuteOfDay: minute, weekdays: days);

Plan plan({required DateTime now, int consumed = 0, List<SupplementSpec> sups = const [], Set<int> done = const {}}) =>
    buildPlan(
      PlanInput(
        settings: settings,
        logicalDay: day,
        now: now,
        consumedMl: consumed,
        bottleLevel: 1.0,
        supplements: sups,
        doneSupplementIds: done,
      ),
    );

void main() {
  test('supplement near a checkpoint merges into it', () {
    final p = plan(now: t(7, 0), sups: [sup(1, 600)]); // 10:00, checkpoint 10:13
    expect(p.supplements, hasLength(1));
    expect(p.supplements.single.mergedCheckpointIndex, 0);
    expect(p.supplements.single.at, t(10, 13));
  });

  test('supplement far from checkpoints stands alone', () {
    final p = plan(now: t(7, 0), sups: [sup(1, 480)]); // 08:00
    expect(p.supplements.single.mergedCheckpointIndex, isNull);
    expect(p.supplements.single.at, t(8, 0));
  });

  test('wrong weekday is skipped', () {
    final p = plan(
      now: t(7, 0),
      sups: [
        sup(1, 480, days: {1, 3}),
      ],
    );
    expect(p.supplements, isEmpty);
  });

  test('already taken today is skipped', () {
    final p = plan(now: t(7, 0), sups: [sup(1, 480)], done: {1});
    expect(p.supplements, isEmpty);
  });

  test('past supplement time is skipped', () {
    final p = plan(now: t(9, 0), sups: [sup(1, 480)]);
    expect(p.supplements, isEmpty);
  });

  test('time before wake fires on the next calendar date and checks its weekday', () {
    final wednesdayOnly = plan(
      now: t(7, 0),
      sups: [
        sup(1, 360, days: {3}),
      ],
    ); // 06:00
    expect(wednesdayOnly.supplements.single.at, DateTime(2026, 12, 9, 6, 0));
    final tuesdayOnly = plan(
      now: t(7, 0),
      sups: [
        sup(1, 360, days: {2}),
      ],
    );
    expect(tuesdayOnly.supplements, isEmpty);
  });

  test('supplements still remind after the water goal is reached', () {
    final p = plan(now: t(7, 0), consumed: 2000, sups: [sup(1, 600)]);
    expect(p.checkpoints, isEmpty);
    expect(p.supplements.single.at, t(10, 0));
    expect(p.supplements.single.mergedCheckpointIndex, isNull);
  });

  test('day-end check scheduled while in the future and goal not reached', () {
    expect(plan(now: t(7, 0)).dayEndCheckAt, t(22, 30));
    expect(plan(now: t(22, 40)).dayEndCheckAt, isNull);
    expect(plan(now: t(7, 0), consumed: 2000).dayEndCheckAt, isNull);
  });
}
