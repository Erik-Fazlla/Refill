import '../notify/reminder_specs.dart';
import 'refill_engine.dart';

/// Runs a notification action, retrying once. Safe because the write and its
/// dedupe claim are one transaction: a retry never writes twice, and a failed
/// replan after a committed write is simply attempted again.
Future<void> runActionWithRetry(
  RefillEngine engine,
  ReminderPayload payload,
  ReminderAction action,
) async {
  try {
    await engine.handleAction(payload, action);
  } catch (_) {
    await engine.handleAction(payload, action);
  }
}
