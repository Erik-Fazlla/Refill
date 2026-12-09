import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/ui/bottle_gauge.dart';
import 'package:refill/ui/theme.dart';

void main() {
  test('lineY maps full to the top of the body and empty to the bottom', () {
    expect(BottleGauge.lineY(1.0, 240), BottleGauge.capHeight);
    expect(BottleGauge.lineY(0.0, 240), 240);
    expect(BottleGauge.lineY(0.5, 240), BottleGauge.capHeight + (240 - BottleGauge.capHeight) / 2);
  });

  testWidgets('renders in light and dark with an accessible label', (tester) async {
    for (final b in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(b),
          home: const Scaffold(body: BottleGauge(level: 0.5, targetLevel: 0.0)),
        ),
      );
      expect(find.bySemanticsLabel('Bottle ½ full'), findsOneWidget);
    }
  });
}
