import '../notify/reminder_specs.dart';

/// Executes reminder specs as OS notifications. Implemented by
/// LocalReminderScheduler; tests use a fake.
abstract interface class ReminderScheduler {
  /// Replace every pending Refill reminder with [specs].
  Future<void> apply(List<ReminderSpec> specs);

  /// Show the once-a-day "goal reached" notification now.
  Future<void> showGoalReached();
}
