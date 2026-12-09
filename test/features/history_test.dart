import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/app_scope.dart';
import 'package:refill/core/day_window.dart';
import 'package:refill/core/models.dart';
import 'package:refill/features/history/history_screen.dart';
import 'package:refill/ui/theme.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('shows streak and average and switches range', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    final today = logicalDayFor(DateTime.now(), 0);
    await tester.runAsync(() async {
      await h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 0, sleepMinute: 1439));
      for (var i = 0; i < 3; i++) {
        final d = DateTime(today.year, today.month, today.day - i);
        await h.repo.addIntake(logicalDay: d, at: d, ml: 2100, source: IntakeSource.quick);
      }
    });
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const Scaffold(body: HistoryScreen()),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('3 day streak'), findsOneWidget);
    expect(find.text('Average 900 ml'), findsOneWidget); // 6300 / 7

    await tester.tap(find.text('30 days'));
    await settle(tester);
    expect(find.text('Average 210 ml'), findsOneWidget); // 6300 / 30
  });

  testWidgets('empty range shows a friendly message', (tester) async {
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
          home: const Scaffold(body: HistoryScreen()),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('No water logged in this range yet.'), findsOneWidget);
  });

  testWidgets('tapping a day shows it as bottles; 30 days adds a heatmap', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    final today = logicalDayFor(DateTime.now(), 0);
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    await tester.runAsync(() async {
      await h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 0, sleepMinute: 1439));
      await h.repo.addIntake(logicalDay: yesterday, at: yesterday, ml: 2625, source: IntakeSource.quick);
      await h.repo.addIntake(logicalDay: today, at: today, ml: 750, source: IntakeSource.quick);
    });
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const Scaffold(body: HistoryScreen()),
        ),
      ),
    );
    await settle(tester);
    // Today is selected first: one full bottle.
    expect(find.textContaining('1 bottle of 750 ml'), findsOneWidget);
    expect(find.byType(MiniBottle), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('bar5')));
    await settle(tester);
    expect(find.textContaining('3.5 bottles of 750 ml'), findsOneWidget);
    expect(find.byType(MiniBottle), findsNWidgets(4)); // 3 full + 1 half
    expect(find.bySemanticsLabel('50% of a bottle'), findsOneWidget);

    expect(find.byType(Heatmap), findsNothing);
    await tester.tap(find.text('30 days'));
    await settle(tester);
    await tester.scrollUntilVisible(find.byType(Heatmap), 300);
    expect(find.byType(Heatmap), findsOneWidget);
    final cell = find.byKey(ValueKey('heat${dayKey(yesterday)}'));
    await tester.ensureVisible(cell);
    await tester.pumpAndSettle();
    await tester.tap(cell);
    await settle(tester);
    await tester.dragUntilVisible(find.byType(DayBottles), find.byType(ListView), const Offset(0, 300));
    expect(find.textContaining('3.5 bottles of 750 ml'), findsOneWidget);
  });
}
