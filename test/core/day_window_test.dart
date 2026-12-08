import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/day_window.dart';

void main() {
  group('logicalDayFor', () {
    test('after wake belongs to same date', () {
      expect(logicalDayFor(DateTime(2026, 12, 8, 7, 0), 420), DateTime(2026, 12, 8));
      expect(logicalDayFor(DateTime(2026, 12, 8, 23, 59), 420), DateTime(2026, 12, 8));
    });

    test('before wake belongs to previous date', () {
      expect(logicalDayFor(DateTime(2026, 12, 9, 1, 0), 420), DateTime(2026, 12, 8));
      expect(logicalDayFor(DateTime(2026, 12, 9, 6, 59), 420), DateTime(2026, 12, 8));
    });

    test('crosses month boundary', () {
      expect(logicalDayFor(DateTime(2027, 1, 1, 2, 0), 420), DateTime(2026, 12, 31));
    });
  });

  group('DayWindow', () {
    test('normal day 07:00–23:00', () {
      final w = DayWindow(logicalDay: DateTime(2026, 12, 8), wakeMinute: 420, sleepMinute: 1380);
      expect(w.reminderStart, DateTime(2026, 12, 8, 7, 30));
      expect(w.reminderEnd, DateTime(2026, 12, 8, 22, 0));
      expect(w.dayEndCheck, DateTime(2026, 12, 8, 22, 30));
      expect(w.at(1440 + 60), DateTime(2026, 12, 9, 1, 0));
    });

    test('sleep after midnight 10:00–01:00', () {
      final w = DayWindow(logicalDay: DateTime(2026, 12, 8), wakeMinute: 600, sleepMinute: 60);
      expect(w.reminderStart, DateTime(2026, 12, 8, 10, 30));
      expect(w.reminderEnd, DateTime(2026, 12, 9, 0, 0));
      expect(w.dayEndCheck, DateTime(2026, 12, 9, 0, 30));
    });
  });

  test('dayKey and dayFromKey round-trip', () {
    expect(dayKey(DateTime(2026, 12, 8)), 20261208);
    expect(dayFromKey(20261208), DateTime(2026, 12, 8));
  });
}
