import 'package:refill/core/models.dart';
import 'package:refill/engine/reminder_scheduler.dart';
import 'package:refill/notify/reminder_specs.dart';

class FakeScheduler implements ReminderScheduler {
  final applied = <List<ReminderSpec>>[];
  var goalReachedShown = 0;

  /// Throw on the next [apply] call (simulates a plugin failure).
  var failNextApply = false;

  List<ReminderSpec> get last => applied.last;
  Set<int> get lastIds => {for (final s in last) s.id};

  @override
  Future<void> apply(List<ReminderSpec> specs) async {
    if (failNextApply) {
      failNextApply = false;
      throw StateError('plugin failed');
    }
    applied.add(specs);
  }

  @override
  Future<void> showGoalReached() async => goalReachedShown++;

  final stockAlerts = <String>[];

  @override
  Future<void> showStockAlert(SupplementSpec supplement, int left) async =>
      stockAlerts.add('${supplement.name}: $left');
}
