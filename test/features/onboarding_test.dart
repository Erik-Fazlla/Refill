import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/app_scope.dart';
import 'package:refill/features/onboarding/onboarding_screen.dart';
import 'package:refill/ui/theme.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('four steps save settings, ask permissions and schedule', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    var done = false;
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(
          theme: buildTheme(Brightness.light),
          home: OnboardingScreen(onDone: () => done = true),
        ),
      ),
    );

    expect(find.text('How big is your bottle?'), findsOneWidget);
    await tester.tap(find.text('1000 ml'));
    await tester.tap(find.text('Next'));
    await tester.pump();

    expect(find.text('Daily goal'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('weight')), '70');
    await tester.pump();
    expect(find.text('2300'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pump();

    expect(find.text('Your day'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pump();

    expect(find.text('Allow reminders'), findsOneWidget);
    await tester.tap(find.text('Allow notifications'));
    await settle(tester);
    expect(h.platform.calls, contains('requestNotifications'));
    expect(find.textContaining('Xiaomi'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await settle(tester);
    final s = (await tester.runAsync(h.repo.loadSettings))!;
    expect([s.bottleMl, s.goalMl, s.wakeMinute, s.sleepMinute], [1000, 2300, 420, 1380]);
    expect(h.scheduler.applied, isNotEmpty);
    expect(done, isTrue);
  });
}
