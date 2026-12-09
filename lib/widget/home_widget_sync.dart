import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../core/bottle.dart';
import '../core/labels.dart';
import '../data/database.dart';
import '../data/database_file.dart';
import '../data/refill_repository.dart';
import '../engine/refill_engine.dart';
import '../notify/local_reminder_scheduler.dart';

const _androidProvider = 'dev.erikfazlla.refill.RefillWidgetProvider';

/// What the home-screen widget shows. All strings: the Android side reads
/// them from SharedPreferences without caring about int widths.
class WidgetState {
  const WidgetState({
    required this.total,
    required this.goal,
    required this.progress,
    required this.next,
    required this.dayEndsAt,
  });

  final String total;
  final String goal;

  /// 0–100.
  final int progress;
  final String next;

  /// When the logical day ends; after it the widget shows an empty day until
  /// the app replans.
  final DateTime dayEndsAt;

  Map<String, String> toData() => {
    'total': total,
    'goal': goal,
    'progress': '$progress',
    'next': next,
    'dayEndsAt': '${dayEndsAt.millisecondsSinceEpoch}',
  };
}

WidgetState widgetStateFor(TodaySnapshot snap) {
  final goal = snap.settings.goalMl;
  final next = snap.plan.checkpoints.isEmpty ? null : snap.plan.checkpoints.first;
  final reached = snap.consumedMl >= goal;
  final day = snap.logicalDay;
  return WidgetState(
    total: '${snap.consumedMl}',
    goal: 'of $goal ml',
    progress: (snap.consumedMl * 100 ~/ goal).clamp(0, 100),
    next: reached
        ? 'Goal reached'
        : next == null
        ? 'No more reminders today'
        : '${hhmm(next.at)} · ${checkpointTitle(next).toLowerCase()}',
    // The next logical day starts at wake time (see logicalDayFor).
    dayEndsAt: DateTime(day.year, day.month, day.day + 1, 0, snap.settings.wakeMinute),
  );
}

/// Push the latest state to the Android widget. Never throws: a widget that
/// is not on the home screen, or a missing plugin, must not break a write.
Future<void> pushHomeWidget(TodaySnapshot snap) async {
  try {
    for (final e in widgetStateFor(snap).toData().entries) {
      await HomeWidget.saveWidgetData<String>(e.key, e.value);
    }
    await HomeWidget.updateWidget(qualifiedAndroidName: _androidProvider);
  } catch (e) {
    debugPrint('home widget update failed: $e');
  }
}

/// Widget buttons, run by home_widget in a background isolate with the app
/// closed: the same engine and write path as the app and notifications.
@pragma('vm:entry-point')
Future<void> refillWidgetCallback(Uri? uri) async {
  final action = uri?.host;
  if (action != 'emptied' && action != 'glass') return;
  try {
    final dbPath = await defaultDbPath();
    final db = RefillDatabase(openRefillFile(dbPath, background: false));
    try {
      final engine = RefillEngine(
        repo: RefillRepository(db),
        scheduler: LocalReminderScheduler(FlutterLocalNotificationsPlugin(), dbPath: dbPath),
        onReplanned: pushHomeWidget,
      );
      // Retry a busy database like notification buttons do, but never write
      // twice: if the entry already landed, only replan.
      final repo = engine.repo;
      final before = await repo.intakeCount();
      for (var attempt = 0; ; attempt++) {
        try {
          if (await repo.intakeCount() > before) {
            await engine.replan();
          } else if (action == 'emptied') {
            await engine.answerBottle(BottleAnswer.empty);
          } else {
            await engine.quickAdd(250);
          }
          break;
        } catch (_) {
          if (attempt >= 2) rethrow;
          await Future<void>.delayed(Duration(milliseconds: 200 * (attempt + 1)));
        }
      }
    } finally {
      await db.close();
    }
  } catch (e) {
    debugPrint('widget action failed: $e');
  }
}
