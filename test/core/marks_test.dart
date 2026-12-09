import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/marks.dart';
import 'package:refill/core/models.dart';

void main() {
  final day = DateTime(2026, 12, 8);
  DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);

  test('one bottle per fill, marks at quarters along the steady pace', () {
    // 07:30–21:30 is 14 h; 2000 ml in 1000 ml bottles: two fills of 7 h each.
    const s = RefillSettings(bottleMl: 1000, goalMl: 2000, wakeMinute: 420, sleepMinute: 1350);
    final fills = bottleMarks(s, day);
    expect(fills.map((f) => f.number), [1, 2]);
    expect(fills[0].marks.map((m) => m.level), markLevels);
    expect(fills[0].marks.map((m) => m.at), [t(7, 30), t(9, 15), t(11, 0), t(12, 45), t(14, 30)]);
    expect(fills[1].marks.first.at, t(14, 30));
    expect(fills[1].marks.last.at, t(21, 30));
  });

  test('the last bottle stops at the goal', () {
    // 3500 ml in 750 ml bottles: 4 full bottles and 2/3 of a fifth.
    const s = RefillSettings(bottleMl: 750, goalMl: 3500, wakeMinute: 420, sleepMinute: 1380);
    final fills = bottleMarks(s, day);
    expect(fills, hasLength(5));
    final last = fills.last.marks;
    expect(last.map((m) => m.level).toList(), [1.0, 0.75, 0.5, closeTo(1 / 3, 1e-9)]);
    expect(last.last.at, t(22, 0)); // the goal at reminder end
  });

  test('nothing to mark without a goal', () {
    const s = RefillSettings(bottleMl: 750, goalMl: 0, wakeMinute: 420, sleepMinute: 1380);
    expect(bottleMarks(s, day), isEmpty);
  });
}
