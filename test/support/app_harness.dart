import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/app_scope.dart';
import 'package:refill/data/database.dart';
import 'package:refill/data/refill_repository.dart';
import 'package:refill/engine/refill_engine.dart';

import 'fake_platform.dart';
import 'fake_scheduler.dart';

/// Real engine and in-memory database behind the widgets; fake plugin edges.
class AppHarness {
  AppHarness() {
    db = RefillDatabase(NativeDatabase.memory());
    repo = RefillRepository(db);
    engine = RefillEngine(repo: repo, scheduler: scheduler);
    services = AppServices(repo: repo, engine: engine, platform: platform);
  }

  late final RefillDatabase db;
  late final RefillRepository repo;
  late final RefillEngine engine;
  late final AppServices services;
  final scheduler = FakeScheduler();
  final platform = FakePlatform();

  Future<void> dispose() => db.close();
}

/// Lets real database futures finish between frames (drift + fake async).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
}
