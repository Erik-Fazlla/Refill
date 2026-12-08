import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' show Database;

/// Where the app keeps its database. The path also travels in notification
/// payloads, so button handlers can open it without plugins.
Future<String> defaultDbPath() async =>
    p.join((await getApplicationSupportDirectory()).path, 'refill.sqlite');

/// Opens the database file. WAL plus a busy timeout let the app and a
/// notification-button isolate write to the same file safely.
QueryExecutor openRefillFile(String path, {bool background = true}) {
  void setup(Database raw) {
    raw.execute('PRAGMA journal_mode = WAL;');
    raw.execute('PRAGMA busy_timeout = 5000;');
  }

  final file = File(path);
  return background
      ? NativeDatabase.createInBackground(file, setup: setup)
      : NativeDatabase(file, setup: setup);
}
