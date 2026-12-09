import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/day_window.dart';
import 'package:refill/core/history.dart';

void main() {
  final today = DateTime(2026, 12, 8);
  int k(int day) => dayKey(DateTime(2026, 12, day));

  test('counts today when reached, then backwards', () {
    expect(goalStreak({k(8): 2000, k(7): 2100, k(6): 2000, k(5): 500}, 2000, today), 3);
  });

  test('today not reached yet does not break the streak', () {
    expect(goalStreak({k(8): 300, k(7): 2000, k(6): 2000}, 2000, today), 2);
  });

  test('no history is zero', () {
    expect(goalStreak({}, 2000, today), 0);
  });

  test('crosses a month boundary', () {
    final jan1 = DateTime(2027, 1, 1);
    expect(goalStreak({dayKey(jan1): 2000, dayKey(DateTime(2026, 12, 31)): 2000}, 2000, jan1), 2);
  });

  test('3.5 bottles is three full and one half', () {
    final b = bottlesFor(2625, 750);
    expect(b.full, 3);
    expect(b.partial, closeTo(0.5, 1e-9));
    expect(bottlesFor(1500, 750), (full: 2, partial: 0.0));
    expect(bottlesFor(0, 750), (full: 0, partial: 0.0));
  });

  test('heat levels step up to the goal', () {
    expect([0, 100, 1000, 1500, 2000, 2600].map((ml) => heatLevel(ml, 2000)), [0, 1, 2, 3, 4, 4]);
  });

  test('heatmap starts on the Monday before the range', () {
    // 30 days ending Wed 9 Dec 2026 start Tue 10 Nov, so the grid starts Mon 9 Nov.
    expect(heatmapStart(DateTime(2026, 12, 9), 30), DateTime(2026, 11, 9));
  });
}
