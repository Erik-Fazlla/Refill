import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'app/app_scope.dart';
import 'app/refill_app.dart';
import 'core/day_window.dart';
import 'core/models.dart';
import 'data/database.dart';
import 'data/database_file.dart';
import 'data/refill_repository.dart';
import 'engine/action_runner.dart';
import 'engine/refill_engine.dart';
import 'health/health_sync.dart';
import 'notify/local_reminder_scheduler.dart';
import 'notify/platform_services.dart';
import 'notify/reminder_specs.dart';
import 'widget/home_widget_sync.dart';
import 'widget/widget_taps.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Draw behind the status and navigation bars; RefillApp colours them.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final dbPath = await defaultDbPath();
  final repo = RefillRepository(RefillDatabase(openRefillFile(dbPath)));
  final plugin = FlutterLocalNotificationsPlugin();
  final scheduler = LocalReminderScheduler(plugin, dbPath: dbPath);
  final healthSync = HealthSync(repo: repo, sink: HealthConnectSink());
  final engine = RefillEngine(
    repo: repo,
    scheduler: scheduler,
    // Every in-app write, app start and resume replan, so intake reaches
    // Health Connect soon after it is logged. Intake logged from a
    // notification or the widget goes out at the next start or resume.
    onReplanned: (snap) async {
      await pushHomeWidget(snap);
      unawaited(healthSync.run().catchError((Object _) => 0));
    },
  );
  final services = AppServices(
    repo: repo,
    engine: engine,
    platform: DevicePlatformServices(plugin),
    logWidgetTaps: () => logWidgetTaps(engine),
  );
  await LocalReminderScheduler.initialize(plugin, onResponse: (r) => _onResponse(r, services, scheduler));
  runApp(RefillApp(services: services));

  final launch = await plugin.getNotificationAppLaunchDetails();
  final response = launch?.notificationResponse;
  if ((launch?.didNotificationLaunchApp ?? false) && response != null) {
    await _onResponse(response, services, scheduler);
  }
  // App start covers reboot, timezone change and day rollover.
  await services.refreshDay();
}

Future<void> _onResponse(NotificationResponse response, AppServices services, LocalReminderScheduler scheduler) async {
  final payload = ReminderPayload.tryDecode(response.payload);
  if (payload == null) return;
  final action = ReminderAction.fromId(response.actionId);
  if (action == null) {
    if (payload.kind == NotificationKind.dayEnd) services.dayEndRequests.value = dayFromKey(payload.dayKey);
    return;
  }
  if (action == ReminderAction.later) {
    await scheduler.snooze(response.id, payload);
    try {
      await services.engine.recordLater(payload);
    } catch (_) {
      // Worst case the nudge comes too.
    }
    return;
  }
  try {
    await runActionWithRetry(services.engine, payload, action);
  } catch (_) {
    // Reconciled by the next replan; the reminder stays answerable.
  }
  services.changed();
}
