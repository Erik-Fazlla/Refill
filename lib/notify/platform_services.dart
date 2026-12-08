import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'local_reminder_scheduler.dart';
import 'reminder_specs.dart';

/// Phone-level things the UI needs. A fake replaces this in widget tests.
abstract interface class PlatformServices {
  Future<bool> notificationsAllowed();
  Future<bool> requestNotifications();
  Future<bool> exactAllowed();
  Future<bool> requestExact();
  Future<bool> isXiaomi();
  Future<void> openAutostart();
  Future<void> openBatterySettings();
  Future<void> sendTestNotification();
}

class DevicePlatformServices implements PlatformServices {
  DevicePlatformServices(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;
  static const _channel = MethodChannel('refill/device');

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> notificationsAllowed() async => await _android?.areNotificationsEnabled() ?? true;

  @override
  Future<bool> requestNotifications() async => await _android?.requestNotificationsPermission() ?? true;

  @override
  Future<bool> exactAllowed() async => await _android?.canScheduleExactNotifications() ?? true;

  @override
  Future<bool> requestExact() async => await _android?.requestExactAlarmsPermission() ?? true;

  @override
  Future<bool> isXiaomi() async {
    try {
      final maker = (await _channel.invokeMethod<String>('manufacturer'))?.toLowerCase();
      return const {'xiaomi', 'redmi', 'poco'}.contains(maker);
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> openAutostart() => _channel.invokeMethod<bool>('openAutostart');

  @override
  Future<void> openBatterySettings() => _channel.invokeMethod<bool>('openBatterySettings');

  @override
  Future<void> sendTestNotification() => _plugin.show(
        testNotificationId,
        'Refill test',
        'Reminders work on this phone.',
        LocalReminderScheduler.details(const []),
      );
}
