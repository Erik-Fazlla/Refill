import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/core/planner.dart';

const settings = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);
final day = DateTime(2026, 12, 8);
DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);

Plan plan({
  required DateTime now,
  int consumed = 0,
  double level = 1.0,
  RefillSettings s = settings,
}) =>
    buildPlan(PlanInput(
      settings: s,
      logicalDay: day,
      now: now,
      consumedMl: consumed,
      bottleLevel: level,
      supplements: const [],
      doneSupplementIds: const {},
    ));

void main() {
  test('fresh day: half-bottle checkpoints, last at window end', () {
    final p = plan(now: t(7, 0));
    expect(p.checkpoints.map((c) => c.targetTotalMl), [375, 750, 1125, 1500, 2000]);
    expect(p.checkpoints.map((c) => c.at),
        [t(10, 13), t(12, 56), t(15, 39), t(18, 23), t(22, 0)]);
    expect(p.checkpoints.map((c) => c.targetLevel).toList(),
        [closeTo(0.5, 1e-9), closeTo(0.0, 1e-9), closeTo(0.5, 1e-9), closeTo(0.0, 1e-9), closeTo(1 / 3, 1e-9)]);
    expect(p.projectedTotalMl, 2000);
    expect(p.goalReached, isFalse);
  });

  test('ahead of pace: fewer, wider-spaced checkpoints', () {
    final p = plan(now: t(10, 0), consumed: 1125);
    expect(p.checkpoints.map((c) => c.targetTotalMl), [1500, 2000]);
    expect(p.checkpoints.map((c) => c.at), [t(15, 9), t(22, 0)]);
  });

  test('behind pace: tighter gaps, never under 30 minutes', () {
    final p = plan(now: t(18, 0), consumed: 375, level: 0.5);
    expect(p.checkpoints.map((c) => c.targetTotalMl), [750, 1125, 1500, 2000]);
    expect(p.checkpoints.map((c) => c.at), [t(18, 55), t(19, 51), t(20, 46), t(22, 0)]);
    var prev = t(18, 0);
    for (final c in p.checkpoints) {
      expect(c.at.difference(prev).inMinutes, greaterThanOrEqualTo(30));
      prev = c.at;
    }
  });

  test('pace cap: cannot catch up, projects honestly', () {
    final p = plan(now: t(21, 0), consumed: 500);
    expect(p.checkpoints.map((c) => c.targetTotalMl), [900, 1300]);
    expect(p.checkpoints.map((c) => c.at), [t(21, 30), t(22, 0)]);
    expect(p.projectedTotalMl, 1300);
    expect(p.goalReached, isFalse);
  });

  test('goal reached: no water checkpoints', () {
    final p = plan(now: t(15, 0), consumed: 2000);
    expect(p.checkpoints, isEmpty);
    expect(p.goalReached, isTrue);
    expect(p.projectedTotalMl, 2000);
  });

  test('after reminder window: no checkpoints, projection is what was drunk', () {
    final p = plan(now: t(22, 10), consumed: 1000);
    expect(p.checkpoints, isEmpty);
    expect(p.projectedTotalMl, 1000);
  });

  test('small bottle, big goal: capped at 12 checkpoints with larger steps', () {
    const s = RefillSettings(bottleMl: 330, goalMl: 3000, wakeMinute: 420, sleepMinute: 1380);
    final p = plan(now: t(7, 0), s: s);
    expect(p.checkpoints, hasLength(12));
    expect(p.checkpoints.first.targetTotalMl, 250);
    expect(p.checkpoints.last.targetTotalMl, 3000);
    expect(p.checkpoints.last.at, t(22, 0));
  });

  test('1500 ml bottle: 750 ml steps', () {
    const s = RefillSettings(bottleMl: 1500, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);
    final p = plan(now: t(7, 0), s: s);
    expect(p.checkpoints.map((c) => c.targetTotalMl), [750, 1500, 2000]);
    expect(p.checkpoints.map((c) => c.at), [t(12, 56), t(18, 23), t(22, 0)]);
  });

  test('sleep after midnight: plan runs past midnight', () {
    const s = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 600, sleepMinute: 60);
    final p = plan(now: t(10, 0), s: s);
    expect(p.checkpoints.first.at.isAfter(t(10, 30)), isTrue);
    expect(p.checkpoints.last.at, DateTime(2026, 12, 9, 0, 0));
    expect(p.checkpoints.last.targetTotalMl, 2000);
  });

  test('now exactly at reminder end: nothing left to plan', () {
    expect(plan(now: t(22, 0), consumed: 500).checkpoints, isEmpty);
  });

  test('now exactly at reminder start plans the full day', () {
    expect(plan(now: t(7, 30)).checkpoints.map((c) => c.at).last, t(22, 0));
    expect(plan(now: t(7, 30)).checkpoints, hasLength(5));
  });

  test('checkpoints at the 30-minute limit keep every gap >= 30 minutes', () {
    const s = RefillSettings(bottleMl: 60, goalMl: 100, wakeMinute: 420, sleepMinute: 1380);
    final p = plan(now: t(20, 30), s: s); // 90 minutes left
    expect(p.checkpoints, hasLength(3));
    var prev = t(20, 30);
    for (final c in p.checkpoints) {
      expect(c.at.difference(prev).inMinutes, greaterThanOrEqualTo(30));
      prev = c.at;
    }
  });
}
