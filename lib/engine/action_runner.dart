import '../notify/reminder_specs.dart';
import 'refill_engine.dart';

/// Runs a notification action, up to three attempts with a short backoff
/// (a concurrent write from the app can make SQLite refuse the first one). Safe because the write and its
/// dedupe claim are one transaction: a retry never writes twice, and a failed
/// replan after a committed write is simply attempted again.
Future<void> runActionWithRetry(
  RefillEngine engine,
  ReminderPayload payload,
  ReminderAction action,
) async {
  for (var attempt = 1;; attempt++) {
    try {
      return await engine.handleAction(payload, action);
    } catch (_) {
      if (attempt == 3) rethrow;
      await Future<void>.delayed(Duration(milliseconds: 200 * attempt));
    }
  }
}
