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
}
