import 'dart:typed_data';

import 'package:refill/notify/platform_services.dart';

class FakePlatform implements PlatformServices {
  var notifications = false;
  var exact = false;
  var xiaomi = true;
  final calls = <String>[];

  @override
  Future<bool> notificationsAllowed() async => notifications;
  @override
  Future<bool> requestNotifications() async {
    calls.add('requestNotifications');
    return notifications = true;
  }

  @override
  Future<bool> exactAllowed() async => exact;
  @override
  Future<bool> requestExact() async {
    calls.add('requestExact');
    return exact = true;
  }

  @override
  Future<bool> isXiaomi() async => xiaomi;
  @override
  Future<void> openAutostart() async => calls.add('openAutostart');
  @override
  Future<void> openBatterySettings() async => calls.add('openBatterySettings');
  @override
  Future<void> sendTestNotification() async => calls.add('test');

  final shared = <String, String>{};
  String? pickResult;

  @override
  Future<void> shareBackup(String fileName, String content) async => shared[fileName] = content;
  @override
  Future<String?> pickBackupFile() async => pickResult;

  final images = <String, Uint8List>{};
  @override
  Future<void> shareImage(String fileName, Uint8List bytes) async => images[fileName] = bytes;

  bool? healthResult = true;
  @override
  Future<bool?> enableHealth() async {
    calls.add('enableHealth');
    return healthResult;
  }
}
