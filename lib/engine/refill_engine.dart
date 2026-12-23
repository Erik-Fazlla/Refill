import '../core/stock.dart';
import '../core/bottle.dart';
import '../core/day_window.dart';
import '../core/models.dart';
import '../core/pace.dart';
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
    this.bottles = const [],
    this.notifying = const {},
    this.missedShown = false,
    this.skippedToday = 0,
  });

  /// Checkpoints of [plan] that will notify; the rest are silent.
  final Set<int> notifying;

  /// Whether the latest missed checkpoint of [plan] sent its reminder.
  final bool missedShown;

  /// Reminders a fixed schedule would have sent today that Refill did not.
  final int skippedToday;

  final RefillSettings settings;
  final List<Bottle> bottles;

  Bottle? get activeBottle => bottles.where((b) => b.active).firstOrNull;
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
/// Days after today that get reminders, so they keep coming if the app
/// is not opened for a while.
const upcomingDays = 2;

class RefillEngine {
  RefillEngine({required this.repo, required this.scheduler, DateTime Function()? now, this.onReplanned})
    : _now = now ?? DateTime.now;

  /// Called with the fresh Today state after every replan (home-screen
  /// widget). Errors are swallowed: it is a display, never a write.
  final Future<void> Function(TodaySnapshot snap)? onReplanned;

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
    final window = DayWindow(logicalDay: day, wakeMinute: s.wakeMinute, sleepMinute: s.sleepMinute);
    final anchor = await repo.lastIntakeAt(day) ?? window.reminderStart;
    final plan = buildPlan(
      PlanInput(
        settings: s,
        logicalDay: day,
        now: now,
        consumedMl: consumed,
        bottleLevel: level,
        supplements: sups,
        doneSupplementIds: done,
        anchor: anchor,
      ),
    );
    final todays = <TodaySupplement>[];
    for (final sup in sups) {
      final at = supplementFireTime(sup, window);
      if (sup.weekdays.contains(at.weekday)) {
        todays.add(TodaySupplement(spec: sup, at: at, done: done.contains(sup.id)));
      }
    }
    todays.sort((a, b) => a.at.compareTo(b.at));
    await repo.markFiredReminders(now);
    final shownAt = await repo.shownReminderTimes(day);
    final shown = shownAt.length;
    return TodaySnapshot(
      settings: s,
      logicalDay: day,
      now: now,
      consumedMl: consumed,
      bottleLevel: level,
      plan: plan,
      supplements: todays,
      bottles: await repo.bottles(),
      notifying: notifyingCheckpoints(
        plan: plan,
        settings: s,
        isToday: true,
        consumedMl: consumed,
        shownToday: shown,
        shownBeforePlan: shownAt.where((t) => !t.isAfter(anchor)).length,
      ),
      missedShown: plan.missed.isNotEmpty && shownAt.any((t) => t.isAtSameMomentAs(plan.missed.last.at)),
      skippedToday: s.remindersEnabled && await repo.remindersTracked(day)
          ? skippedReminders(settings: s, logicalDay: day, now: now, shown: shown)
          : 0,
    );
  }

  Future<Plan?> replan() async {
    final snap = await snapshot();
    if (snap == null) return null;
    final s = snap.settings;
    final sups = await repo.activeSupplements();
    final upcoming = [
      for (var i = 1; i <= upcomingDays; i++)
        buildPlan(
          PlanInput(
            settings: s,
            logicalDay: DateTime(snap.logicalDay.year, snap.logicalDay.month, snap.logicalDay.day + i),
            now: snap.now,
            consumedMl: 0,
            bottleLevel: 1.0,
            supplements: sups,
            doneSupplementIds: const {},
          ),
        ),
    ];
    try {
      await _apply(snap, upcoming, sups);
    } finally {
      try {
        await onReplanned?.call(snap);
      } catch (_) {}
    }
    return snap.plan;
  }

  Future<void> _apply(TodaySnapshot snap, List<Plan> upcoming, List<SupplementSpec> sups) async {
    final s = snap.settings;
    final quiet = s.quietUntil;
    final todayOn = quiet == null || !snap.now.isBefore(quiet);
    final upcomingNotify = [for (final p in upcoming) notifyingCheckpoints(plan: p, settings: s, isToday: false)];
    final snoozed = await repo.snoozedSince(snap.now.subtract(nudgeDelay));
    bool replacedByLater(ReminderPayload p) =>
        p.isNudge && snoozed.any((x) => x.$1.isAtSameMomentAs(p.scheduledAt) && x.$2 == p.nudgeRef);
    final specs = s.remindersEnabled
        ? buildReminders(
            today: todayOn ? snap.plan : null,
            upcoming: upcoming,
            settings: s,
            supplements: {for (final x in sups) x.id: x},
            todayNotify: snap.notifying,
            upcomingNotify: upcomingNotify,
            nudgeMissed: snap.missedShown,
            now: snap.now,
          )
        : const <ReminderSpec>[];
    await scheduler.apply([
      for (final spec in specs)
        if (!replacedByLater(spec.payload)) spec,
    ]);
    // Remember which water reminders are out, so the next replan can tell
    // which of them fired (for the budget and the skipped count).
    await repo.recordScheduledReminders([
      if (s.remindersEnabled && todayOn)
        for (final i in snap.notifying) (snap.logicalDay, snap.plan.checkpoints[i].at),
      if (s.remindersEnabled)
        for (var d = 0; d < upcoming.length; d++)
          for (final i in upcomingNotify[d]) (upcoming[d].logicalDay, upcoming[d].checkpoints[i].at),
    ], snap.now);
  }

  /// Returns null for [BottleAnswer.later]: nothing changes, the caller snoozes.
  /// [logicalDay] is the day of the reminder being answered, for late taps.
  Future<Plan?> answerBottle(BottleAnswer answer, {DateTime? logicalDay}) async {
    if (answer == BottleAnswer.later) return null;
    final ok = await _write((s, now) => _writeBottle(s, now, answer, logicalDay));
    return ok ? replan() : null;
  }

  /// Switch to another bottle; it counts as just filled.
  Future<Plan?> switchBottle(int bottleId) async {
    final ok = await _write(
      (s, now) => repo.activateBottle(bottleId, logicalDay: logicalDayFor(now, s.wakeMinute), at: now),
    );
    return ok ? replan() : null;
  }

  /// First run: today's plan starts now with a full bottle, not at wake time.
  Future<Plan?> startDay() async {
    final ok = await _write(
      (s, now) => repo.addIntake(
        logicalDay: logicalDayFor(now, s.wakeMinute),
        at: now,
        ml: 0,
        source: IntakeSource.bottle,
        bottleLevelAfter: 1,
      ),
    );
    return ok ? replan() : null;
  }

  Future<Plan?> quickAdd(int ml) async {
    final ok = await _write(
      (s, now) =>
          repo.addIntake(logicalDay: logicalDayFor(now, s.wakeMinute), at: now, ml: ml, source: IntakeSource.quick),
    );
    return ok ? replan() : null;
  }

  /// A home-screen widget button. [tapId] is the tap's time in milliseconds:
  /// the drink is logged at that time, and only once per id. The caller replans.
  Future<void> logWidgetTap(int tapId, String action) async {
    if (action != 'emptied' && action != 'glass') return;
    final at = DateTime.fromMillisecondsSinceEpoch(tapId);
    await _write(
      (s, now) => repo.transaction(() async {
        final first = await repo.claimAnswer(kind: NotificationKind.widget, refId: tapId, scheduledAt: at, at: now);
        if (!first) return;
        if (action == 'emptied') {
          await _writeBottle(s, at, BottleAnswer.empty, null);
        } else {
          await repo.addIntake(
            logicalDay: logicalDayFor(at, s.wakeMinute),
            at: at,
            ml: 250,
            source: IntakeSource.quick,
          );
        }
      }),
    );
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

  Future<Plan?> markSupplement(int supplementId, SupplementStatus status, {DateTime? logicalDay}) async {
    final alerts = <(SupplementSpec, int)>[];
    final bool ok;
    try {
      ok = await _write(
        (s, now) => repo.transaction(() async {
          final day = logicalDay ?? logicalDayFor(now, s.wakeMinute);
          final before = await repo.supplementStatus(supplementId, day);
          await repo.logSupplement(supplementId: supplementId, logicalDay: day, status: status, at: now);
          // Stock follows the latest status: a dose counts once while it
          // is "taken", and comes back if it is changed to skipped.
          if (status == SupplementStatus.taken && before != SupplementStatus.taken) {
            await _takeStock(supplementId, alerts);
          } else if (status == SupplementStatus.skipped && before == SupplementStatus.taken) {
            await _returnStock(supplementId);
          }
        }),
      );
    } finally {
      await _showStockAlerts(alerts);
    }
    return ok ? replan() : null;
  }

  /// "Later" was pressed: replans must not bring this reminder's nudge back.
  Future<void> recordLater(ReminderPayload payload) => repo.claimAnswer(
    kind: NotificationKind.nudge,
    refId: payload.nudgeRef,
    scheduledAt: payload.scheduledAt,
    at: _now(),
  );

  /// A notification button. The dedupe claim and the write are one
  /// transaction; `later` is the scheduler's job and is ignored here.
  Future<void> handleAction(ReminderPayload payload, ReminderAction action) async {
    if (action == ReminderAction.later) return;
    final day = dayFromKey(payload.dayKey);
    final alerts = <(SupplementSpec, int)>[];
    final bool ok;
    try {
      ok = await _write(
        (s, now) => repo.transaction(() async {
          final first = await repo.claimAnswer(
            kind: payload.kind,
            refId: payload.ref,
            scheduledAt: payload.scheduledAt,
            at: now,
          );
          if (!first) return;
          switch (action) {
            case ReminderAction.emptied || ReminderAction.half:
              // Stale: the bottle was already answered (in the app) after
              // this reminder went out, so this tap would count it twice.
              final last = await repo.lastBottleAnswerAt(day);
              if (last != null && last.isAfter(payload.scheduledAt)) return;
              await _writeBottle(
                s,
                now,
                action == ReminderAction.emptied ? BottleAnswer.empty : BottleAnswer.half,
                day,
              );
            case ReminderAction.taken || ReminderAction.skip:
              final status = action == ReminderAction.taken ? SupplementStatus.taken : SupplementStatus.skipped;
              final done = await repo.doneSupplementIds(day);
              for (final id in payload.supplementIds) {
                if (done.contains(id)) continue;
                await repo.logSupplement(supplementId: id, logicalDay: day, status: status, at: now);
                if (status == SupplementStatus.taken) await _takeStock(id, alerts);
              }
            case ReminderAction.later:
              break;
          }
        }),
      );
    } finally {
      // Shown even if a later step throws: the claim makes a retry return
      // early, so this is the only chance for a once-only alert.
      await _showStockAlerts(alerts);
    }
    if (ok) await replan();
  }

  /// Count one dose off the stock; remember a threshold alert to show after
  /// the transaction commits.
  Future<void> _takeStock(int supplementId, List<(SupplementSpec, int)> alerts) async {
    final sup = await repo.supplementById(supplementId);
    if (sup == null || sup.stock == null) return;
    final r = applyTake(stock: sup.stock, perDose: sup.pillsPerDose, warnAt: sup.warnAt);
    await repo.setStock(supplementId, r.stock);
    if (r.alert != StockAlert.none) alerts.add((sup, r.stock!));
  }

  Future<void> _returnStock(int supplementId) async {
    final sup = await repo.supplementById(supplementId);
    if (sup == null || sup.stock == null) return;
    await repo.setStock(supplementId, sup.stock! + sup.pillsPerDose);
  }

  Future<void> _showStockAlerts(List<(SupplementSpec, int)> alerts) async {
    for (final (sup, left) in alerts) {
      try {
        await scheduler.showStockAlert(sup, left);
      } catch (_) {
        // A failed alert must not undo or block the logged dose.
      }
    }
  }

  Future<void> _writeBottle(RefillSettings s, DateTime now, BottleAnswer answer, DateTime? logicalDay) async {
    final day = logicalDay ?? logicalDayFor(now, s.wakeMinute);
    final update = applyBottleAnswer(
      level: await repo.bottleLevel(day, asOf: now),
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
