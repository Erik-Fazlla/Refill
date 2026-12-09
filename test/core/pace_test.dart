import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/core/pace.dart';
import 'package:refill/core/planner.dart';

const settings = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);
final day = DateTime(2026, 12, 8);
DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);

Plan plan({required DateTime now, int consumed = 0}) => buildPlan(
  PlanInput(
    settings: settings,
    logicalDay: day,
    now: now,
    consumedMl: consumed,
    bottleLevel: 1,
    supplements: const [],
    doneSupplementIds: const {},
  ),
);

void main() {
  test('ideal pace runs from 0 at reminder start to the goal at reminder end', () {
    // Reminders run 07:30–22:00.
    expect(idealTotalAt(settings, day, t(7, 0)), 0);
    expect(idealTotalAt(settings, day, t(7, 30)), 0);
    expect(idealTotalAt(settings, day, t(14, 45)), 1000);
    expect(idealTotalAt(settings, day, t(22, 0)), 2000);
    expect(idealTotalAt(settings, day, t(23, 0)), 2000);
  });

  test('pickSpread keeps an even spread that ends on the last item', () {
    expect(pickSpread(5, 2), [2, 4]);
    expect(pickSpread(5, 3), [1, 2, 4]);
    expect(pickSpread(3, 5), [0, 1, 2]);
    expect(pickSpread(5, 0), isEmpty);
    expect(pickSpread(5, -1), isEmpty);
  });

  test('without quiet mode or budget every checkpoint notifies', () {
    final p = plan(now: t(7, 0));
    expect(notifyingCheckpoints(plan: p, settings: settings, isToday: true), {0, 1, 2, 3, 4});
  });

  test('quiet mode silences checkpoints the user is already ahead of', () {
    final quiet = settings.copyWith(onlyWhenBehind: true);
    // 1125 ml by 10:00; the 15:09 checkpoint's ideal pace is ~1055 ml.
    final p = plan(now: t(10, 0), consumed: 1125);
    expect(p.checkpoints.map((c) => c.at), [t(15, 9), t(22, 0)]);
    expect(notifyingCheckpoints(plan: p, settings: quiet, isToday: true, consumedMl: 1125), {1});
    // Upcoming days start from zero, so quiet mode does not apply to them.
    expect(notifyingCheckpoints(plan: p, settings: quiet, isToday: false), {0, 1});
  });

  test('the budget spreads what is left after reminders already shown today', () {
    final budget = settings.copyWith(reminderBudget: 4);
    final p = plan(now: t(7, 0));
    expect(notifyingCheckpoints(plan: p, settings: budget, isToday: true, shownToday: 2), {2, 4});
    expect(notifyingCheckpoints(plan: p, settings: budget, isToday: true, shownToday: 4), isEmpty);
    expect(notifyingCheckpoints(plan: p, settings: budget, isToday: false, shownToday: 4), hasLength(4));
  });

  test('skipped = fixed-schedule reminders due so far minus reminders shown', () {
    // A fixed schedule fires 10:13, 12:56, 15:39, 18:23, 22:00.
    expect(skippedReminders(settings: settings, logicalDay: day, now: t(16, 0), shown: 1), 2);
    expect(skippedReminders(settings: settings, logicalDay: day, now: t(16, 0), shown: 5), 0);
    expect(skippedReminders(settings: settings, logicalDay: day, now: t(9, 0), shown: 0), 0);
  });
}
