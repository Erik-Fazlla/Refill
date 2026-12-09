import '../core/models.dart';
import '../notify/reminder_specs.dart';

/// Executes reminder specs as OS notifications. Implemented by
/// LocalReminderScheduler; tests use a fake.
abstract interface class ReminderScheduler {
  /// Replace every pending Refill reminder with [specs].
  Future<void> apply(List<ReminderSpec> specs);

  /// Show the once-a-day "goal reached" notification now.
  Future<void> showGoalReached();

  /// "Vitamin D: 7 left" (or none left) after a take crossed a threshold.
  Future<void> showStockAlert(SupplementSpec supplement, int left);
}
