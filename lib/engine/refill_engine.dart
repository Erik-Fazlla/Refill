import '../core/bottle.dart';
import '../core/day_window.dart';
import '../core/models.dart';
import '../core/planner.dart';
import '../data/refill_repository.dart';
import '../notify/reminder_specs.dart';
import 'reminder_scheduler.dart';

class TodaySupplement {
  const TodaySupplement({required this.spec, required this.at, required this.done});

  final SupplementSpec spec;
  final DateTime at;
  final bool done;
}

/// Everything the Today screen shows, computed without scheduling anything.
class TodaySnapshot {
  const TodaySnapshot({
    required this.settings,
    required this.logicalDay,
    required this.now,
    required this.consumedMl,
    required this.bottleLevel,
    required this.plan,
    required this.supplements,
  });

  final RefillSettings settings;
  final DateTime logicalDay;
  final DateTime now;
  final int consumedMl;
  final double bottleLevel;
  final Plan plan;
  final List<TodaySupplement> supplements;
}

/// The single pipeline: every event writes to the repository, then [replan]
/// rebuilds today's and tomorrow's reminders and hands them to the scheduler.
/// The UI and the notification handlers both call this class.
class RefillEngine {
  RefillEngine({
    required this.repo,
    required this.scheduler,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final RefillRepository repo;
  final ReminderScheduler scheduler;
  final DateTime Function() _now;

  Future<TodaySnapshot?> snapshot() async {
    final s = await repo.loadSettings();
    if (s == null) return null;
    final now = _now();
    final day = logicalDayFor(now, s.wakeMinute);
    final sups = await repo.activeSupplements();
    final done = await repo.doneSupplementIds(day);
    final consumed = await repo.consumedMl(day);
    final level = await repo.bottleLevel(day);
    final plan = buildPlan(PlanInput(
      settings: s,
      logicalDay: day,
      now: now,
      consumedMl: consumed,
      bottleLevel: level,
      supplements: sups,
      doneSupplementIds: done,
    ));
    final window = DayWindow(logicalDay: day, wakeMinute: s.wakeMinute, sleepMinute: s.sleepMinute);
    final todays = <TodaySupplement>[];
    for (final sup in sups) {
      final at = supplementFireTime(sup, window);
      if (sup.weekdays.contains(at.weekday)) {
        todays.add(TodaySupplement(spec: sup, at: at, done: done.contains(sup.id)));
      }
    }
    todays.sort((a, b) => a.at.compareTo(b.at));
    return TodaySnapshot(
      settings: s,
      logicalDay: day,
      now: now,
      consumedMl: consumed,
      bottleLevel: level,
      plan: plan,
      supplements: todays,
    );
  }

  Future<Plan?> replan() async {
    final snap = await snapshot();
    if (snap == null) return null;
    final s = snap.settings;
    final sups = await repo.activeSupplements();
    final tomorrow = buildPlan(PlanInput(
      settings: s,
      logicalDay: DateTime(snap.logicalDay.year, snap.logicalDay.month, snap.logicalDay.day + 1),
      now: snap.now,
      consumedMl: 0,
      bottleLevel: 1.0,
      supplements: sups,
      doneSupplementIds: const {},
    ));
    final quiet = s.quietUntil;
    final todayOn = quiet == null || !snap.now.isBefore(quiet);
    await scheduler.apply(s.remindersEnabled
        ? buildReminders(
            today: todayOn ? snap.plan : null,
            tomorrow: tomorrow,
            settings: s,
            supplements: {for (final x in sups) x.id: x},
          )
        : const []);
    return snap.plan;
  }

  /// Returns null for [BottleAnswer.later]: nothing changes, the caller snoozes.
  /// [logicalDay] is the day of the reminder being answered, for late taps.
  Future<Plan?> answerBottle(BottleAnswer answer, {DateTime? logicalDay}) async {
    if (answer == BottleAnswer.later) return null;
    final ok = await _write((s, now) => _writeBottle(s, now, answer, logicalDay));
    return ok ? replan() : null;
  }

  Future<Plan?> quickAdd(int ml) async {
    final ok = await _write((s, now) => repo.addIntake(
          logicalDay: logicalDayFor(now, s.wakeMinute),
          at: now,
          ml: ml,
          source: IntakeSource.quick,
        ));
    return ok ? replan() : null;
  }

  Future<Plan?> dayEndLevel(double reportedLevel, {DateTime? logicalDay}) async {
    final ok = await _write((s, now) async {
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
    });
    return ok ? replan() : null;
  }

  Future<Plan?> markSupplement(
    int supplementId,
    SupplementStatus status, {
    DateTime? logicalDay,
  }) async {
    final ok = await _write((s, now) => repo.logSupplement(
          supplementId: supplementId,
          logicalDay: logicalDay ?? logicalDayFor(now, s.wakeMinute),
          status: status,
          at: now,
        ));
    return ok ? replan() : null;
  }

  /// A notification button. The dedupe claim and the write are one
  /// transaction; `later` is the scheduler's job and is ignored here.
  Future<void> handleAction(ReminderPayload payload, ReminderAction action) async {
    if (action == ReminderAction.later) return;
    final day = dayFromKey(payload.dayKey);
    final ok = await _write((s, now) => repo.transaction(() async {
          final first = await repo.claimAnswer(
            kind: payload.kind,
            refId: payload.ref,
            scheduledAt: payload.scheduledAt,
            at: now,
          );
          if (!first) return;
          switch (action) {
            case ReminderAction.emptied:
              await _writeBottle(s, now, BottleAnswer.empty, day);
            case ReminderAction.half:
              await _writeBottle(s, now, BottleAnswer.half, day);
            case ReminderAction.taken || ReminderAction.skip:
              final status = action == ReminderAction.taken ? SupplementStatus.taken : SupplementStatus.skipped;
              for (final id in payload.supplementIds) {
                await repo.logSupplement(supplementId: id, logicalDay: day, status: status, at: now);
              }
            case ReminderAction.later:
              break;
          }
        }));
    if (ok) await replan();
  }

  Future<void> _writeBottle(RefillSettings s, DateTime now, BottleAnswer answer, DateTime? logicalDay) async {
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
  }

  /// Runs [write], then shows "goal reached" if this write crossed today's goal.
  Future<bool> _write(Future<void> Function(RefillSettings s, DateTime now) write) async {
    final s = await repo.loadSettings();
    if (s == null) return false;
    final now = _now();
    final today = logicalDayFor(now, s.wakeMinute);
    final before = await repo.consumedMl(today);
    await write(s, now);
    final after = await repo.consumedMl(today);
    if (before < s.goalMl && after >= s.goalMl && s.remindersEnabled) {
      await scheduler.showGoalReached();
    }
    return true;
  }
}
