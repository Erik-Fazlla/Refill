import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/app_scope.dart';
import 'package:refill/core/models.dart';
import 'package:refill/features/settings/settings_screen.dart';
import 'package:refill/ui/theme.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('edit goal, toggle reminders, pause today, reliability actions', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(
      () => h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380)),
    );
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );
    await settle(tester);

    await tester.tap(find.text('Daily goal'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '2500');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect((await tester.runAsync(h.repo.loadSettings))!.goalMl, 2500);
    expect(find.text('2500 ml'), findsOneWidget);

    await tester.tap(find.text('Reminders'));
    await settle(tester);
    expect((await tester.runAsync(h.repo.loadSettings))!.remindersEnabled, isFalse);
    expect(h.scheduler.last, isEmpty);
    await tester.tap(find.text('Reminders'));
    await settle(tester);

    await tester.tap(find.text('Only when behind'));
    await settle(tester);
    expect((await tester.runAsync(h.repo.loadSettings))!.onlyWhenBehind, isTrue);
    await tester.tap(find.byKey(const Key('reminderBudget')));
    await settle(tester);
    await tester.tap(find.text('6').last);
    await settle(tester);
    expect((await tester.runAsync(h.repo.loadSettings))!.reminderBudget, 6);

    await tester.ensureVisible(find.text('Pause for today'));
    await settle(tester);
    await tester.tap(find.text('Pause for today'));
    await settle(tester);
    expect((await tester.runAsync(h.repo.loadSettings))!.quietUntil, isNotNull);

    await tester.tap(find.text('Send test notification'));
    await tester.tap(find.text('Turn on autostart'));
    await settle(tester);
    expect(h.platform.calls, containsAll(['test', 'openAutostart']));
  });

  testWidgets('backup: export shares a file, restore asks then replaces', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = AppHarness();
    addTearDown(h.dispose);
    final day = DateTime(2026, 12, 8);
    await tester.runAsync(() async {
      await h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380));
      await h.repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 9), ml: 300, source: IntakeSource.quick);
    });
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );
    await settle(tester);

    await tester.tap(find.text('Export backup'));
    await settle(tester);
    expect(h.platform.shared.keys.single, startsWith('refill-backup-'));
    final text = h.platform.shared.values.single;

    await tester.runAsync(
      () => h.repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 10), ml: 700, source: IntakeSource.quick),
    );
    h.platform.pickResult = text;
    await tester.tap(find.text('Restore from backup'));
    await settle(tester);
    expect(find.textContaining('1 water entries from 8 Dec 2026'), findsOneWidget);
    await tester.tap(find.text('Replace'));
    await settle(tester);
    expect(await tester.runAsync(() => h.repo.consumedMl(day)), 300);

    h.platform.pickResult = 'not json';
    await tester.tap(find.text('Restore from backup'));
    await settle(tester);
    expect(find.text('This file is not a Refill backup.'), findsOneWidget);
  });

  testWidgets('bottles: add one, then use it', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(
      () => h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380)),
    );
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('My bottle'), findsOneWidget);

    await tester.tap(find.text('Add bottle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('bottleName')), 'Work');
    await tester.enterText(find.byKey(const Key('bottleSize')), '50');
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Enter 100–3000'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('bottleSize')), '500');
    await tester.tap(find.text('Save'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Work'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'Work'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use now'));
    await settle(tester);
    expect((await tester.runAsync(h.repo.loadSettings))!.bottleMl, 500);
  });

  testWidgets('Health Connect: turning it on asks first and starts from today', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(() async {
      await h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380));
      await h.repo.addIntake(
        logicalDay: DateTime(2020, 1, 1),
        at: DateTime(2020, 1, 1, 9),
        ml: 250,
        source: IntakeSource.quick,
      );
    });
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: const Scaffold(body: SettingsScreen()),
        ),
      ),
    );
    await settle(tester);
    await tester.scrollUntilVisible(
      find.byKey(const Key('healthSync')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    h.platform.healthResult = false;
    await tester.tap(find.byKey(const Key('healthSync')));
    await settle(tester);
    expect(find.text('Refill needs permission to add water in Health Connect.'), findsOneWidget);
    expect((await tester.runAsync(h.repo.loadSettings))!.healthSync, isFalse);

    h.platform.healthResult = true;
    await tester.tap(find.byKey(const Key('healthSync')));
    await settle(tester);
    expect((await tester.runAsync(h.repo.loadSettings))!.healthSync, isTrue);
    // The old entry is not sent.
    expect(await tester.runAsync(h.repo.healthSyncedId), await tester.runAsync(h.repo.maxIntakeId));
  });
}
