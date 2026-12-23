import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../data/database.dart';
import '../data/database_file.dart';
import '../data/refill_repository.dart';
import '../engine/refill_engine.dart';
import '../notify/local_reminder_scheduler.dart';
import 'home_widget_sync.dart';

const _channel = MethodChannel('refill/widget_taps');

/// The queue of widget taps kept by the Android side (WidgetTaps.kt).
class WidgetTapQueue {
  const WidgetTapQueue();

  Future<List<String>> pending() async => await _channel.invokeListMethod<String>('pending') ?? const [];
  Future<void> done(List<String> taps) => _channel.invokeMethod('done', taps);
}

/// Logs every queued tap, oldest first, until the queue is empty. A tap
/// leaves the queue only after it is stored; logging it
/// again after a crash does nothing, so taps are neither lost nor doubled.
Future<void> logWidgetTaps(RefillEngine engine, {WidgetTapQueue queue = const WidgetTapQueue()}) async {
  while (true) {
    final taps = await queue.pending();
    if (taps.isEmpty) return;
    for (var attempt = 1; ; attempt++) {
      try {
        for (final tap in taps) {
          final [id, action] = tap.split('|');
          await engine.logWidgetTap(int.parse(id), action);
        }
        break;
      } catch (_) {
        if (attempt == 3) rethrow;
        await Future<void>.delayed(Duration(milliseconds: 200 * attempt));
      }
    }
    // The drinks are stored; the next start or resume replans again anyway.
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        await engine.replan();
        break;
      } catch (_) {
        await Future<void>.delayed(Duration(milliseconds: 200 * attempt));
      }
    }
    await queue.done(taps);
  }
}

/// Entry point of the engine WidgetTaps.kt starts when a button is tapped.
@pragma('vm:entry-point')
Future<void> widgetTapsMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  var logged = false;
  try {
    final dbPath = await defaultDbPath();
    final db = RefillDatabase(openRefillFile(dbPath, background: false));
    try {
      await logWidgetTaps(
        RefillEngine(
          repo: RefillRepository(db),
          scheduler: LocalReminderScheduler(FlutterLocalNotificationsPlugin(), dbPath: dbPath),
          onReplanned: pushHomeWidget,
        ),
      );
      logged = true;
    } finally {
      await db.close();
    }
  } catch (e) {
    debugPrint('widget taps stay queued: $e');
  } finally {
    await _channel.invokeMethod<void>('finished', logged);
  }
}
