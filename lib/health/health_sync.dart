import 'package:health/health.dart';

import '../data/refill_repository.dart';

/// Where intake is written. A fake replaces Health Connect in tests.
abstract interface class HealthSink {
  /// Writes [ml] of water drunk at [at]; true when stored.
  Future<bool> writeWater({required DateTime at, required int ml, required String recordId});
}

class HealthConnectSink implements HealthSink {
  HealthConnectSink([Health? health]) : _health = health ?? Health();

  final Health _health;
  bool _configured = false;

  @override
  Future<bool> writeWater({required DateTime at, required int ml, required String recordId}) async {
    if (!_configured) {
      await _health.configure();
      _configured = true;
    }
    return _health.writeHealthData(
      value: ml / 1000,
      unit: HealthDataUnit.LITER,
      type: HealthDataType.WATER,
      startTime: at,
      endTime: at.add(const Duration(minutes: 1)),
      clientRecordId: recordId,
      recordingMethod: RecordingMethod.manual,
    );
  }
}

/// Sends intake logged since the last sync to [sink], oldest first. Stops
/// at the first failure and keeps the marker there, so nothing is skipped
/// and nothing is sent twice (each record also carries a stable id).
class HealthSync {
  HealthSync({required this.repo, required this.sink});

  final RefillRepository repo;
  final HealthSink sink;
  Future<int>? _running;

  /// Runs in a row that could not send anything. After [maxFailedRuns] the
  /// sync turns itself off (permission revoked, Health Connect removed), and
  /// turning it back on in Settings asks again.
  int _failedRuns = 0;
  static const maxFailedRuns = 3;

  /// Number of entries sent. Calls while one runs share it.
  Future<int> run() => _running ??= _run().whenComplete(() => _running = null);

  Future<int> _run() async {
    final settings = await repo.loadSettings();
    if (settings == null || !settings.healthSync) return 0;
    var sent = 0;
    for (final (id, at, ml) in await repo.intakeAfter(await repo.healthSyncedId())) {
      bool ok;
      try {
        ok = await sink.writeWater(at: at, ml: ml, recordId: 'refill-intake-$id');
      } catch (_) {
        ok = false;
      }
      if (!ok) {
        if (sent == 0 && ++_failedRuns >= maxFailedRuns) {
          _failedRuns = 0;
          final now = await repo.loadSettings();
          if (now != null) await repo.saveSettings(now.copyWith(healthSync: false));
        }
        return sent;
      }
      _failedRuns = 0;
      await repo.setHealthSyncedId(id);
      sent++;
    }
    return sent;
  }
}
