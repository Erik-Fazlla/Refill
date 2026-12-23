import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/models.dart';
import '../data/database.dart';
import '../data/database_file.dart';
import '../data/refill_repository.dart';
import '../engine/action_runner.dart';
import '../engine/refill_engine.dart';
import '../engine/reminder_scheduler.dart';
import '../widget/home_widget_sync.dart';
import 'reminder_specs.dart';

const reminderChannelId = 'reminders';

/// Button presses while the app may not be running. Opens its own database
/// connection from the path in the payload; never crashes the isolate.
@pragma('vm:entry-point')
Future<void> refillActionInBackground(NotificationResponse response) async {
  try {
    final payload = ReminderPayload.tryDecode(response.payload);
    final action = ReminderAction.fromId(response.actionId);
    if (payload == null || action == null || payload.dbPath.isEmpty) return;
    final scheduler = LocalReminderScheduler(FlutterLocalNotificationsPlugin(), dbPath: payload.dbPath);
    if (action == ReminderAction.later) await scheduler.snooze(response.id, payload);
    final db = RefillDatabase(openRefillFile(payload.dbPath, background: false));
    try {
      final engine = RefillEngine(repo: RefillRepository(db), scheduler: scheduler, onReplanned: pushHomeWidget);
      if (action == ReminderAction.later) {
        await engine.recordLater(payload);
      } else {
        await runActionWithRetry(engine, payload, action);
      }
    } finally {
      await db.close();
    }
  } catch (_) {
    // A lost answer is replanned on next app open; never crash here.
  }
}

class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler(this._plugin, {required this.dbPath});

  final FlutterLocalNotificationsPlugin _plugin;
  final String dbPath;

  static Future<void> initialize(
    FlutterLocalNotificationsPlugin plugin, {
    required void Function(NotificationResponse) onResponse,
  }) async {
    await plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_drop'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: onResponse,
      onDidReceiveBackgroundNotificationResponse: refillActionInBackground,
    );
    await plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            reminderChannelId,
            'Reminders',
            description: 'Water and supplement reminders',
            importance: Importance.high,
          ),
        );
  }

  static NotificationDetails details(List<ReminderAction> actions) => NotificationDetails(
    android: AndroidNotificationDetails(
      reminderChannelId,
      'Reminders',
      channelDescription: 'Water and supplement reminders',
      importance: Importance.high,
      priority: Priority.high,
      actions: [for (final a in actions) AndroidNotificationAction(a.name, a.label)],
    ),
    iOS: const DarwinNotificationDetails(),
  );

  @override
  Future<void> apply(List<ReminderSpec> specs) async {
    for (final pending in await _plugin.pendingNotificationRequests()) {
      // Snoozed copies are the user's own "Later" and survive replans; a
      // stale one is harmless because the engine ignores already-answered taps.
      if (pending.id < snoozeIdBase) await _plugin.cancel(pending.id);
    }
    final exact = await _canExact();
    final now = DateTime.now();
    for (final spec in specs) {
      if (spec.at.isAfter(now)) await _schedule(spec, exact);
    }
  }

  @override
  Future<void> showGoalReached() =>
      _plugin.show(goalReachedId, 'Goal reached', 'You hit your water goal for today.', details(const []));

  @override
  Future<void> showStockAlert(SupplementSpec supplement, int left) => _plugin.show(
    stockAlertIdBase + supplement.id % 30,
    left == 0 ? '${supplement.name}: none left' : '${supplement.name}: $left left',
    left == 0 ? 'Time to open a new pack.' : 'Time to buy a new pack.',
    details(const []),
  );

  /// "Later": the same reminder again after the snooze length, in the snooze
  /// id range, and without the pending nudge (Later replaces it).
  Future<void> snooze(int? id, ReminderPayload payload) async {
    // Matched by content: replans hand the same ids to other reminders.
    for (final pending in await _plugin.pendingNotificationRequests()) {
      final other = ReminderPayload.tryDecode(pending.payload);
      if (other != null && other.isNudge && sameReminder(other, payload)) await _plugin.cancel(pending.id);
    }
    await _schedule(
      ReminderSpec(
        id: snoozeIdFor(id ?? 990),
        at: DateTime.now().add(Duration(minutes: payload.snoozeMinutes)),
        title: payload.title,
        body: payload.body,
        payload: payload,
        actions: actionsFor(payload.kind),
      ),
      await _canExact(),
    );
  }

  Future<void> _schedule(ReminderSpec spec, bool exact) => _plugin.zonedSchedule(
    spec.id,
    spec.title,
    spec.body,
    // Duration-from-now anchoring in UTC (PersonalOS pattern): no timezone
    // database or plugin needed, correct across DST.
    tz.TZDateTime.now(tz.UTC).add(spec.at.difference(DateTime.now())),
    details(spec.actions),
    androidScheduleMode: exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
    payload: spec.payload.withDbPath(dbPath).encode(),
  );

  Future<bool> _canExact() async =>
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.canScheduleExactNotifications() ??
      true;
}
