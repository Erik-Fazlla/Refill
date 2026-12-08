import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';

void main() {
  test('weekday mask round-trips', () {
    const days = {1, 3, 7}; // Mon, Wed, Sun
    final mask = weekdaysToMask(days);
    expect(mask, 1 | 4 | 64);
    expect(maskToWeekdays(mask), days);
  });

  test('every day mask contains all weekdays', () {
    expect(maskToWeekdays(everyDayMask), {1, 2, 3, 4, 5, 6, 7});
  });

  test('settings default snooze is 30 minutes', () {
    const s = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);
    expect(s.snoozeMinutes, 30);
  });
}
