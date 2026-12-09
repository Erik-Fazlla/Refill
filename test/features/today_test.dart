import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/app_scope.dart';
import 'package:refill/core/day_window.dart';
import 'package:refill/core/models.dart';
import 'package:refill/features/today/today_screen.dart';
import 'package:refill/ui/theme.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('quick-add and bottle answers write through the engine', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(
      () => h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 0, sleepMinute: 1439)),
    );
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const Scaffold(body: TodayScreen()),
        ),
      ),
    );
    await settle(tester);
    expect(find.textContaining('of 2000 ml', findRichText: true), findsOneWidget);
    expect(find.text('Notifications are off'), findsOneWidget); // FakePlatform starts denied

    // The quick actions sit below the bottle card, off the test screen.
    await tester.scrollUntilVisible(find.text('+ Glass 250'), 200);
    await tester.tap(find.text('+ Glass 250'));
    await settle(tester);
    await tester.tap(find.text('At ½'));
    await settle(tester);
    await tester.scrollUntilVisible(find.textContaining('of 2000 ml', findRichText: true), -200);

    final day = logicalDayFor(DateTime.now(), 0);
    expect(await tester.runAsync(() => h.repo.consumedMl(day)), 625);
    expect(find.textContaining('625', findRichText: true), findsOneWidget);
  });

  testWidgets('header celebrates once the goal is reached', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(() async {
      await h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 0, sleepMinute: 1439));
      final day = logicalDayFor(DateTime.now(), 0);
      await h.repo.addIntake(logicalDay: day, at: DateTime.now(), ml: 2100, source: IntakeSource.quick);
    });
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const Scaffold(body: TodayScreen()),
        ),
      ),
    );
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text("You hit today's goal"), findsOneWidget);
  });

  testWidgets('switch bottle from Today', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(() async {
      await h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 0, sleepMinute: 1439));
      await h.repo.addBottle(name: 'Work', ml: 500);
    });
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const Scaffold(body: TodayScreen()),
        ),
      ),
    );
    await settle(tester);
    expect(find.widgetWithText(TextButton, 'My bottle'), findsOneWidget);

    await tester.tap(find.byKey(const Key('bottleSwitch')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Work'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextButton, 'Work'), findsOneWidget);
    expect((await tester.runAsync(h.repo.loadSettings))!.bottleMl, 500);
  });

  test('next pill stays inside the bottle card at every level', () {
    for (final level in [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final top = pillTop(level, 250);
      expect(top, greaterThanOrEqualTo(96));
      expect(top + pillHeight, lessThanOrEqualTo(250));
    }
  });
}
