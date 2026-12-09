import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/app_scope.dart';
import 'package:refill/core/models.dart';
import 'package:refill/features/supplements/supplements_screen.dart';
import 'package:refill/ui/theme.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('add a supplement, then remove it', (tester) async {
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
        child: MaterialApp(theme: buildTheme(Brightness.light), home: const SupplementsScreen()),
      ),
    );
    await settle(tester);
    expect(find.text('Add the pills or supplements you take.'), findsOneWidget);

    await tester.tap(find.byTooltip('Add supplement'));
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Enter a name'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('name')), 'Vitamin D');
    await tester.enterText(find.byKey(const Key('dose')), '1000 IU');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.widgetWithText(ListTile, 'Vitamin D'), findsOneWidget);
    expect((await tester.runAsync(h.repo.activeSupplements))!.single.name, 'Vitamin D');
    expect(h.scheduler.applied, isNotEmpty);

    await tester.tap(find.widgetWithText(ListTile, 'Vitamin D'));
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await settle(tester);
    expect(await tester.runAsync(h.repo.activeSupplements), isEmpty);
  });

  testWidgets('stock: badge, new pack, untracked when empty', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(() async {
      await h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380));
      await h.repo.addSupplement(
        name: 'Vitamin D',
        dose: '1000 IU',
        minuteOfDay: 540,
        weekdays: {1, 2, 3, 4, 5, 6, 7},
        stock: 5,
      );
    });
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(theme: buildTheme(Brightness.light), home: const SupplementsScreen()),
      ),
    );
    await settle(tester);
    expect(find.text('5 left'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'Vitamin D'));
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ New pack'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '35'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(find.text('35 left'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'Vitamin D'));
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('stock')), '');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    await tester.pumpAndSettle();
    expect(find.text('35 left'), findsNothing);
    expect((await tester.runAsync(h.repo.activeSupplements))!.single.stock, isNull);
  });

  testWidgets('timing and keep-apart: warning, one-tap move, saved', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(() async {
      await h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380));
      await h.repo.addSupplement(name: 'Calcium', dose: '', minuteOfDay: 8 * 60, weekdays: {1, 2, 3, 4, 5, 6, 7});
      await h.repo.addSupplement(name: 'Iron', dose: '', minuteOfDay: 9 * 60, weekdays: {1, 2, 3, 4, 5, 6, 7});
    });
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(theme: buildTheme(Brightness.light), home: const SupplementsScreen()),
      ),
    );
    await settle(tester);

    await tester.tap(find.widgetWithText(ListTile, 'Iron'));
    await settle(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empty stomach'));
    await tester.tap(find.byKey(const Key('apartFrom')));
    await settle(tester);
    await tester.tap(find.text('Calcium').last);
    await settle(tester);
    expect(find.text('Less than 2 h from Calcium'), findsOneWidget);
    await tester.tap(find.byKey(const Key('moveTime')));
    await settle(tester);
    expect(find.text('Less than 2 h from Calcium'), findsNothing);
    await tester.tap(find.text('Save'));
    await settle(tester);

    final iron = (await tester.runAsync(h.repo.activeSupplements))!.firstWhere((s) => s.name == 'Iron');
    expect(iron.timing, SupplementTiming.emptyStomach);
    expect(iron.minuteOfDay, 10 * 60);
    expect(iron.apartFrom, isNotNull);
    expect(find.textContaining('on an empty stomach'), findsOneWidget);
  });
}
