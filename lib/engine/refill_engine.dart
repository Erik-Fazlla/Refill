import '../core/bottle.dart';
import '../core/day_window.dart';
import '../core/models.dart';
import '../core/planner.dart';
import '../data/refill_repository.dart';
import 'reminder_scheduler.dart';

/// The single pipeline: every event writes to the repository, then [replan]
/// rebuilds the plan and hands it to the scheduler. The UI and the background
/// notification handler both call this class; there is no other write path.
class RefillEngine {
  RefillEngine({
    required this.repo,
    required this.scheduler,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final RefillRepository repo;
  final ReminderScheduler scheduler;
  final DateTime Function() _now;

  Future<Plan?> replan() async {
    final s = await repo.loadSettings();
    if (s == null) return null;
    final now = _now();
    final day = logicalDayFor(now, s.wakeMinute);
    final plan = buildPlan(PlanInput(
      settings: s,
      logicalDay: day,
      now: now,
      consumedMl: await repo.consumedMl(day),
      bottleLevel: await repo.bottleLevel(day),
      supplements: await repo.activeSupplements(),
      doneSupplementIds: await repo.doneSupplementIds(day),
    ));
    await scheduler.apply(plan);
    return plan;
  }

  /// Returns null for [BottleAnswer.later]: nothing changes, the caller snoozes.
  ///
  /// [logicalDay] is the day of the notification being answered; pass it so a
  /// late tap (after the next wake time) is logged to the right day.
  Future<Plan?> answerBottle(BottleAnswer answer, {DateTime? logicalDay}) async {
    if (answer == BottleAnswer.later) return null;
    final s = await repo.loadSettings();
    if (s == null) return null;
    final now = _now();
    final day = logicalDay ?? logicalDayFor(now, s.wakeMinute);
    final update = applyBottleAnswer(
      level: await repo.bottleLevel(day),
      answer: answer,
      bottleMl: s.bottleMl,
    );
    await repo.addIntake(
      logicalDay: day,
      at: now,
      ml: update.loggedMl,
      source: IntakeSource.bottle,
      bottleLevelAfter: update.levelAfter,
    );
    return replan();
  }

  Future<Plan?> quickAdd(int ml) async {
    final s = await repo.loadSettings();
    if (s == null) return null;
    final now = _now();
    await repo.addIntake(
      logicalDay: logicalDayFor(now, s.wakeMinute),
      at: now,
      ml: ml,
      source: IntakeSource.quick,
    );
    return replan();
  }

  Future<Plan?> dayEndLevel(double reportedLevel, {DateTime? logicalDay}) async {
    final s = await repo.loadSettings();
    if (s == null) return null;
    final now = _now();
    final day = logicalDay ?? logicalDayFor(now, s.wakeMinute);
    final update = applyDayEndLevel(
      level: await repo.bottleLevel(day),
      reportedLevel: reportedLevel,
      bottleMl: s.bottleMl,
    );
    await repo.addIntake(
      logicalDay: day,
      at: now,
      ml: update.loggedMl,
      source: IntakeSource.dayEndFix,
      bottleLevelAfter: update.levelAfter,
    );
    return replan();
  }

  Future<Plan?> markSupplement(
    int supplementId,
    SupplementStatus status, {
    DateTime? logicalDay,
  }) async {
    final s = await repo.loadSettings();
    if (s == null) return null;
    final now = _now();
    await repo.logSupplement(
      supplementId: supplementId,
      logicalDay: logicalDay ?? logicalDayFor(now, s.wakeMinute),
      status: status,
      at: now,
    );
    return replan();
  }
}
