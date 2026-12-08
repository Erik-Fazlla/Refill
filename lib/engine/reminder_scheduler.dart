import '../core/planner.dart';

/// Turns a plan into OS notifications. Plan 2 provides the real implementation.
abstract interface class ReminderScheduler {
  /// Replace every scheduled Refill reminder with the ones in [plan].
  Future<void> apply(Plan plan);
}
