import 'package:refill/core/planner.dart';
import 'package:refill/engine/reminder_scheduler.dart';

class FakeScheduler implements ReminderScheduler {
  final applied = <Plan>[];

  Plan get last => applied.last;

  @override
  Future<void> apply(Plan plan) async => applied.add(plan);
}
