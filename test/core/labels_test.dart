import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/labels.dart';
import 'package:refill/core/planner.dart';

Checkpoint cp(double level) => Checkpoint(at: DateTime(2026, 12, 8, 10, 13), targetTotalMl: 375, targetLevel: level);

Plan plan({bool reached = false, int projected = 2000, int checkpoints = 1}) => Plan(
  logicalDay: DateTime(2026, 12, 8),
  checkpoints: [for (var i = 0; i < checkpoints; i++) cp(0.5)],
  supplements: const [],
  dayEndCheckAt: null,
  projectedTotalMl: projected,
  goalReached: reached,
);

void main() {
  test('hhmm pads and minuteLabel converts minutes of day', () {
    expect(hhmm(DateTime(2026, 12, 8, 7, 5)), '07:05');
    expect(minuteLabel(1380), '23:00');
  });

  test('levelLabel uses fractions, empty and full', () {
    expect(levelLabel(0.0), 'empty');
    expect(levelLabel(0.25), '¼');
    expect(levelLabel(0.5), '½');
    expect(levelLabel(0.75), '¾');
    expect(levelLabel(1.0), 'full');
    expect(levelLabel(1 / 3), '33%');
  });

  test('checkpointTitle', () {
    expect(checkpointTitle(cp(0.0)), 'Finish your bottle');
    expect(checkpointTitle(cp(0.5)), 'Drink down to ½');
  });

  test('paceText', () {
    expect(paceText(plan(reached: true), 2000), 'Goal reached');
    expect(paceText(plan(), 2000), 'On track');
    expect(paceText(plan(projected: 1700), 2000), 'On track for 1.7 L');
    expect(paceText(plan(projected: 1200, checkpoints: 0), 2000), '1.2 L today');
  });

  test('weekday labels', () {
    expect(weekdayName(DateTime(2026, 12, 8)), 'Tuesday');
    expect(weekdaysLabel({1, 2, 3, 4, 5, 6, 7}), 'Every day');
    expect(weekdaysLabel({1, 2, 3, 4, 5}), 'Weekdays');
    expect(weekdaysLabel({5, 1}), 'Mon, Fri');
  });

  test('goal suggestion is 33 ml per kg rounded to 50', () {
    expect(suggestGoalMl(70), 2300);
    expect(suggestGoalMl(60), 2000);
  });

  test('history labels', () {
    expect(shortDayLabel(DateTime(2026, 12, 9)), 'Wed 9 Dec');
    expect(litres(3500), '3.5 L');
    expect(litres(3000), '3 L');
    expect(bottleCountLabel(1), '1 bottle');
    expect(bottleCountLabel(3.5), '3.5 bottles');
    expect(bottleCountLabel(3.0833), '3.1 bottles');
  });
}
