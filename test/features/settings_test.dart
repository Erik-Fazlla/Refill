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
    await tester.runAsync(() => h.repo.saveSettings(
        const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380)));
    await tester.pumpWidget(AppScope(
      services: h.services,
      child: MaterialApp(theme: buildTheme(Brightness.light), home: const Scaffold(body: SettingsScreen())),
    ));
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

    await tester.tap(find.text('Pause for today'));
    await settle(tester);
    expect((await tester.runAsync(h.repo.loadSettings))!.quietUntil, isNotNull);

    await tester.tap(find.text('Send test notification'));
    await tester.tap(find.text('Turn on autostart'));
    await settle(tester);
    expect(h.platform.calls, containsAll(['test', 'openAutostart']));
  });
}
