import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/stock.dart';

void main() {
  StockResult take(int? stock, {int perDose = 1, int warnAt = 7}) =>
      applyTake(stock: stock, perDose: perDose, warnAt: warnAt);

  test('untracked stock stays untracked', () {
    final r = take(null);
    expect([r.stock, r.alert], [null, StockAlert.none]);
  });
  test('normal take subtracts one dose', () {
    final r = take(20, perDose: 2);
    expect([r.stock, r.alert], [18, StockAlert.none]);
  });
  test('crossing the threshold warns once', () {
    expect(take(8).alert, StockAlert.low);
    expect(take(8).stock, 7);
    expect(take(7).alert, StockAlert.none);
  });
  test('reaching zero says empty, never below zero', () {
    expect([take(1).stock, take(1).alert], [0, StockAlert.empty]);
    expect([take(1, perDose: 3).stock, take(1, perDose: 3).alert], [0, StockAlert.empty]);
    expect([take(0).stock, take(0).alert], [0, StockAlert.none]);
  });
  test('a big dose from above the threshold straight to zero says empty', () {
    expect(take(8, perDose: 8).alert, StockAlert.empty);
  });
}
