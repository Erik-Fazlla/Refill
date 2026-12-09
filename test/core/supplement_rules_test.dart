import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/core/supplement_rules.dart';

SupplementSpec sup(int id, int minute, {Set<int> days = const {1, 2, 3, 4, 5, 6, 7}, int? apartFrom, int hours = 2}) =>
    SupplementSpec(
      id: id,
      name: 'S$id',
      dose: '1',
      minuteOfDay: minute,
      weekdays: days,
      apartFrom: apartFrom,
      apartHours: hours,
    );

void main() {
  test('too close: suggests the time just past the gap, on the same side', () {
    final iron = sup(1, 9 * 60, apartFrom: 2);
    final calcium = sup(2, 8 * 60);
    final c = spacingConflict(iron, [iron, calcium])!;
    expect(c.other.id, 2);
    expect(c.hours, 2);
    expect(c.suggestedMinute, 10 * 60);
  });

  test('the rule works from either side', () {
    final iron = sup(1, 9 * 60, apartFrom: 2, hours: 3);
    final calcium = sup(2, 8 * 60);
    expect(spacingConflict(calcium, [iron, calcium])!.suggestedMinute, 6 * 60);
  });

  test('far enough apart, or never on the same day: no conflict', () {
    final iron = sup(1, 11 * 60, apartFrom: 2);
    expect(spacingConflict(iron, [iron, sup(2, 9 * 60)]), isNull);
    final weekend = sup(1, 9 * 60, days: {6, 7}, apartFrom: 2);
    expect(
      spacingConflict(weekend, [
        weekend,
        sup(2, 9 * 60, days: {1, 2}),
      ]),
      isNull,
    );
  });

  test('when the later slot is past midnight, suggests earlier', () {
    final a = sup(1, 23 * 60, apartFrom: 2, hours: 3);
    expect(spacingConflict(a, [a, sup(2, 22 * 60)])!.suggestedMinute, 19 * 60);
  });

  test('timing labels', () {
    expect(timingLabel(SupplementTiming.any), isNull);
    expect(timingLabel(SupplementTiming.withFood), 'with food');
  });

  test('times after midnight count as late in the day', () {
    // Wake 07:00: 01:00 is two hours after 23:00, not 22 hours before it.
    final a = sup(1, 60, apartFrom: 2, hours: 3);
    final c = spacingConflict(a, [a, sup(2, 23 * 60)], wakeMinute: 420)!;
    expect(c.suggestedMinute, 2 * 60);
    expect(spacingConflict(a, [a, sup(2, 23 * 60)]), isNull);
  });
}
