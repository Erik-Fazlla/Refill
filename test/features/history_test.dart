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
    await tester.pumpWidget(AppScope(
      services: h.services,
      child: MaterialApp(theme: buildTheme(Brightness.light), home: const Scaffold(body: HistoryScreen())),
    ));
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
    await tester.runAsync(() => h.repo.saveSettings(
        const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 0, sleepMinute: 1439)));
    await tester.pumpWidget(AppScope(
      services: h.services,
      child: MaterialApp(theme: buildTheme(Brightness.light), home: const Scaffold(body: HistoryScreen())),
    ));
    await settle(tester);
    expect(find.text('No water logged in this range yet.'), findsOneWidget);
  });
}
