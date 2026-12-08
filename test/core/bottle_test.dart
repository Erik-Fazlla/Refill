import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/bottle.dart';

void main() {
  group('applyBottleAnswer', () {
    test('empty from full logs whole bottle and refills', () {
      final u = applyBottleAnswer(level: 1.0, answer: BottleAnswer.empty, bottleMl: 750);
      expect(u.loggedMl, 750);
      expect(u.levelAfter, 1.0);
    });

    test('empty from half logs half', () {
      final u = applyBottleAnswer(level: 0.5, answer: BottleAnswer.empty, bottleMl: 750);
      expect(u.loggedMl, 375);
      expect(u.levelAfter, 1.0);
    });

    test('half from full logs half', () {
      final u = applyBottleAnswer(level: 1.0, answer: BottleAnswer.half, bottleMl: 750);
      expect(u.loggedMl, 375);
      expect(u.levelAfter, 0.5);
    });

    test('half when already at or below half logs nothing', () {
      final u = applyBottleAnswer(level: 0.5, answer: BottleAnswer.half, bottleMl: 750);
      expect(u.loggedMl, 0);
      expect(u.levelAfter, 0.5);
    });

    test('later logs nothing', () {
      final u = applyBottleAnswer(level: 1.0, answer: BottleAnswer.later, bottleMl: 750);
      expect(u.loggedMl, 0);
      expect(u.levelAfter, 1.0);
    });
  });

  group('applyDayEndLevel', () {
    test('full bottle reported a quarter left logs three quarters', () {
      final u = applyDayEndLevel(level: 1.0, reportedLevel: 0.25, bottleMl: 750);
      expect(u.loggedMl, 563); // 562.5 rounds up
      expect(u.levelAfter, 0.25);
    });

    test('reported higher than known logs nothing but trusts the report', () {
      final u = applyDayEndLevel(level: 0.5, reportedLevel: 1.0, bottleMl: 750);
      expect(u.loggedMl, 0);
      expect(u.levelAfter, 1.0);
    });
  });

  group('levelAfterDrinking', () {
    test('within one bottle', () {
      expect(levelAfterDrinking(level: 1.0, drinkMl: 375, bottleMl: 750), closeTo(0.5, 1e-9));
    });

    test('exactly finishing the bottle is empty', () {
      expect(levelAfterDrinking(level: 1.0, drinkMl: 750, bottleMl: 750), closeTo(0.0, 1e-9));
    });

    test('crossing a refill', () {
      expect(levelAfterDrinking(level: 1.0, drinkMl: 1125, bottleMl: 750), closeTo(0.5, 1e-9));
      expect(levelAfterDrinking(level: 1.0, drinkMl: 2000, bottleMl: 750), closeTo(250 / 750, 1e-9));
    });
  });
}
