import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/app_scope.dart';
import 'package:refill/core/marks.dart';
import 'package:refill/core/models.dart';
import 'package:refill/features/marks/marks_screen.dart';
import 'package:refill/ui/marks_strip.dart';
import 'package:refill/ui/theme.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('shows one bottle per fill and shares a printable strip', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(
      () => h.repo.saveSettings(const RefillSettings(bottleMl: 1000, goalMl: 2000, wakeMinute: 420, sleepMinute: 1350)),
    );
    await tester.pumpWidget(
      AppScope(
        services: h.services,
        child: MaterialApp(theme: buildTheme(Brightness.dark), home: const TimeMarksScreen()),
      ),
    );
    await settle(tester);
    expect(find.text('Bottle 1'), findsOneWidget);
    expect(find.text('Bottle 2'), findsOneWidget);

    await tester.tap(find.byKey(const Key('printMarks')));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '18');
    await tester.tap(find.text('Save'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await settle(tester);
    expect((await tester.runAsync(h.repo.loadSettings))!.markHeightCm, 18);
    final png = h.platform.images['refill-time-marks.png'];
    expect(png, isNotNull);
    expect(png!.sublist(1, 4), 'PNG'.codeUnits);
  });

  test('strip height matches the bottle at 300 dpi', () async {
    const s = RefillSettings(bottleMl: 1000, goalMl: 2000, wakeMinute: 420, sleepMinute: 1350);
    final fills = bottleMarks(s, DateTime(2026, 12, 8));
    final png = await renderMarksStrip(fills: fills, heightCm: 10, title: 't');
    // PNG height is big-endian at bytes 20–23.
    final h = png[20] << 24 | png[21] << 16 | png[22] << 8 | png[23];
    expect(h, (10 * dotsPerCm + 0.8 * dotsPerCm * 2 + 1.6 * dotsPerCm).ceil());
  });

  test('the strip says 300 dpi so it prints at real size', () async {
    const s = RefillSettings(bottleMl: 1000, goalMl: 2000, wakeMinute: 420, sleepMinute: 1350);
    final png = await renderMarksStrip(fills: bottleMarks(s, DateTime(2026, 12, 8)), heightCm: 5, title: 't');
    // pHYs follows IHDR at byte 33: length 9, type, 11811 px/m both ways, unit metre.
    expect(String.fromCharCodes(png.sublist(37, 41)), 'pHYs');
    expect(png[41] << 24 | png[42] << 16 | png[43] << 8 | png[44], 11811);
    expect(png[49], 1);
    // CRC of "IEND" is the PNG standard's well-known AE426082, so the CRC routine is right.
    expect(png.sublist(png.length - 4), [0xAE, 0x42, 0x60, 0x82]);
  });
}
