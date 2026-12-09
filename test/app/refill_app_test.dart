import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/refill_app.dart';
import 'package:refill/core/models.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('no settings shows onboarding', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.pumpWidget(RefillApp(services: h.services));
    await settle(tester);
    expect(find.text('How big is your bottle?'), findsOneWidget);
  });

  testWidgets('with settings shows the four tabs and a day-end request opens the sheet', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(
      () => h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380)),
    );
    await tester.pumpWidget(RefillApp(services: h.services));
    await settle(tester);
    for (final tab in ['Today', 'Supplements', 'History', 'Settings']) {
      expect(find.text(tab), findsWidgets);
    }
    h.services.dayEndRequests.value = DateTime(2026, 12, 8);
    await tester.pumpAndSettle();
    expect(find.text('How full is your bottle now?'), findsOneWidget);
  });
}
