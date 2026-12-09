import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:health/health.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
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

  /// Save [content] as [fileName] in the app's temp folder and open the
  /// system share sheet for it (backup export).
  Future<void> shareBackup(String fileName, String content);

  /// Let the user pick a backup file; its text, or null if cancelled.
  Future<String?> pickBackupFile();

  /// Save [bytes] as [fileName] in the temp folder and share it (printable marks).
  Future<void> shareImage(String fileName, Uint8List bytes);

  /// Asks for permission to write water to Health Connect. Null when Health
  /// Connect is not on this phone; otherwise whether it was granted.
  Future<bool?> enableHealth();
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

  @override
  Future<void> shareBackup(String fileName, String content) async {
    final file = File(p.join((await getTemporaryDirectory()).path, fileName));
    await file.writeAsString(content);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], subject: 'Refill backup'));
  }

  @override
  Future<String?> pickBackupFile() async {
    final file = await FilePicker.pickFile(dialogTitle: 'Choose a Refill backup');
    if (file == null) return null;
    return utf8.decode(await file.readAsBytes(), allowMalformed: true);
  }

  @override
  Future<void> shareImage(String fileName, Uint8List bytes) async {
    final file = File(p.join((await getTemporaryDirectory()).path, fileName));
    await file.writeAsBytes(bytes);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        subject: 'Refill time marks',
      ),
    );
  }

  @override
  Future<bool?> enableHealth() async {
    final health = Health();
    await health.configure();
    final status = await health.getHealthConnectSdkStatus();
    if (status == HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired) {
      await health.installHealthConnect();
      return false;
    }
    if (status != HealthConnectSdkStatus.sdkAvailable) return null;
    return health.requestAuthorization([HealthDataType.WATER], permissions: [HealthDataAccess.WRITE]);
  }
}
