/// Pill stock maths, pure so it is easy to test.
enum StockAlert { none, low, empty }

class StockResult {
  const StockResult(this.stock, this.alert);

  /// Pills left after the take; null when stock is not tracked.
  final int? stock;
  final StockAlert alert;
}

/// One "Taken": subtract [perDose] (never below 0). Alerts fire only when a
/// threshold is crossed, so each warning is shown once: [StockAlert.low] when
/// the stock drops to [warnAt] or below, [StockAlert.empty] when it hits 0.
StockResult applyTake({required int? stock, int perDose = 1, int warnAt = 7}) {
  if (stock == null) return const StockResult(null, StockAlert.none);
  final next = stock - perDose < 0 ? 0 : stock - perDose;
  if (next == 0 && stock > 0) return const StockResult(0, StockAlert.empty);
  if (stock > warnAt && next <= warnAt) return StockResult(next, StockAlert.low);
  return StockResult(next, StockAlert.none);
}
