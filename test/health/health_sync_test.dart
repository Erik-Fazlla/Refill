import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/data/database.dart';
import 'package:refill/data/refill_repository.dart';
import 'package:refill/health/health_sync.dart';

class FakeSink implements HealthSink {
  final written = <(DateTime, int, String)>[];
  int failAfter = 1 << 30;

  @override
  Future<bool> writeWater({required DateTime at, required int ml, required String recordId}) async {
    if (written.length >= failAfter) return false;
    written.add((at, ml, recordId));
    return true;
  }
}

void main() {
  late RefillDatabase db;
  late RefillRepository repo;
  late FakeSink sink;
  late HealthSync sync;
  final day = DateTime(2026, 12, 8);
  const base = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);

  Future<int> add(int h, int ml) async {
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, h), ml: ml, source: IntakeSource.quick);
    return repo.maxIntakeId();
  }

  setUp(() async {
    db = RefillDatabase(NativeDatabase.memory());
    repo = RefillRepository(db);
    sink = FakeSink();
    sync = HealthSync(repo: repo, sink: sink);
    await repo.saveSettings(base);
  });
  tearDown(() => db.close());

  test('off by default: nothing is sent', () async {
    await add(9, 250);
    expect(await sync.run(), 0);
    expect(sink.written, isEmpty);
  });

  test('sends new entries once, oldest first, skipping zero and undo rows', () async {
    await repo.saveSettings(base.copyWith(healthSync: true));
    final a = await add(9, 250);
    await add(10, 0);
    final b = await add(11, 300);
    expect(await sync.run(), 2);
    expect(sink.written.map((w) => (w.$2, w.$3)), [(250, 'refill-intake-$a'), (300, 'refill-intake-$b')]);
    expect(await sync.run(), 0);
    final c = await add(12, 200);
    await sync.run();
    expect(sink.written.last.$3, 'refill-intake-$c');
  });

  test('a failed write stops the sync and is retried next time', () async {
    await repo.saveSettings(base.copyWith(healthSync: true));
    await add(9, 250);
    await add(10, 300);
    sink.failAfter = 1;
    expect(await sync.run(), 1);
    sink.failAfter = 1 << 30;
    expect(await sync.run(), 1);
    expect(sink.written.map((w) => w.$2), [250, 300]);
  });

  test('saving settings keeps the sync marker', () async {
    await repo.saveSettings(base.copyWith(healthSync: true));
    await add(9, 250);
    await sync.run();
    final marker = await repo.healthSyncedId();
    await repo.saveSettings(base.copyWith(healthSync: true, goalMl: 2500));
    expect(await repo.healthSyncedId(), marker);
  });

  test('maxIntakeIdBefore starts the sync at a given time', () async {
    final a = await add(6, 100);
    await add(9, 250);
    expect(await repo.maxIntakeIdBefore(DateTime(2026, 12, 8, 7)), a);
  });

  test('turns itself off after repeated runs that send nothing', () async {
    await repo.saveSettings(base.copyWith(healthSync: true));
    await add(9, 250);
    sink.failAfter = 0;
    for (var i = 0; i < HealthSync.maxFailedRuns; i++) {
      await sync.run();
    }
    expect((await repo.loadSettings())!.healthSync, isFalse);
  });
}
