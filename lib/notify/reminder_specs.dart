import 'dart:convert';

import '../core/day_window.dart';
import '../core/labels.dart';
import '../core/models.dart';
import '../core/planner.dart';
import '../core/supplement_rules.dart';

const nudgeDelay = Duration(minutes: 20);
const goalReachedId = 950;

/// Low-stock alerts use 960..989 (one per supplement, id % 30).
const stockAlertIdBase = 960;
const testNotificationId = 999;

enum ReminderAction {
  emptied('Emptied & refilled'),
  half('At ½'),
  later('Later'),
  taken('Taken'),
  skip('Skip');

  const ReminderAction(this.label);
  final String label;

  static ReminderAction? fromId(String? id) {
    for (final a in values) {
      if (a.name == id) return a;
    }
    return null;
  }
}

List<ReminderAction> actionsFor(NotificationKind kind) => switch (kind) {
  NotificationKind.checkpoint => const [ReminderAction.emptied, ReminderAction.half, ReminderAction.later],
  NotificationKind.merged => const [ReminderAction.emptied, ReminderAction.half, ReminderAction.taken],
  NotificationKind.supplement => const [ReminderAction.taken, ReminderAction.skip],
  _ => const [],
};

/// Everything a notification button needs to act without the app: which
/// reminder it was, its logical day, and where the database lives.
class ReminderPayload {
  const ReminderPayload({
    required this.kind,
    required this.dayKey,
    required this.ref,
    required this.scheduledAt,
    this.supplementIds = const [],
    this.isNudge = false,
    this.snoozeMinutes = 30,
    this.title = '',
    this.body = '',
    this.dbPath = '',
  });

  final NotificationKind kind;
  final int dayKey;
  final int ref;

  /// The original reminder's time; nudges share it, so answering either once is enough.
  final DateTime scheduledAt;
  final List<int> supplementIds;
  final bool isNudge;
  final int snoozeMinutes;
  final String title;
  final String body;
  final String dbPath;

  ReminderPayload _copy({bool? isNudge, String? dbPath}) => ReminderPayload(
    kind: kind,
    dayKey: dayKey,
    ref: ref,
    scheduledAt: scheduledAt,
    supplementIds: supplementIds,
    isNudge: isNudge ?? this.isNudge,
    snoozeMinutes: snoozeMinutes,
    title: title,
    body: body,
    dbPath: dbPath ?? this.dbPath,
  );

  ReminderPayload asNudge() => _copy(isNudge: true);
  ReminderPayload withDbPath(String path) => _copy(dbPath: path);

  String encode() => jsonEncode({
    'k': kind.name,
    'd': dayKey,
    'r': ref,
    'at': scheduledAt.millisecondsSinceEpoch,
    's': supplementIds,
    'n': isNudge,
    'z': snoozeMinutes,
    't': title,
    'b': body,
    'db': dbPath,
  });

  static ReminderPayload? tryDecode(String? raw) {
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return ReminderPayload(
        kind: NotificationKind.values.byName(m['k'] as String),
        dayKey: m['d'] as int,
        ref: m['r'] as int,
        scheduledAt: DateTime.fromMillisecondsSinceEpoch(m['at'] as int),
        supplementIds: [for (final id in m['s'] as List) id as int],
        isNudge: m['n'] as bool,
        snoozeMinutes: m['z'] as int,
        title: m['t'] as String,
        body: m['b'] as String,
        dbPath: m['db'] as String,
      );
    } catch (_) {
      return null;
    }
  }
}

class ReminderSpec {
  const ReminderSpec({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    required this.payload,
    required this.actions,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;
  final ReminderPayload payload;
  final List<ReminderAction> actions;
}

/// Every reminder for today (if not paused) and tomorrow.
/// [upcoming] are the following days in order (slot 1, 2, ...), so reminders
/// keep coming for a while even if the app is not opened.
List<ReminderSpec> buildReminders({
  required Plan? today,
  required List<Plan> upcoming,
  required RefillSettings settings,
  required Map<int, SupplementSpec> supplements,
  Set<int>? todayNotify,
  List<Set<int>>? upcomingNotify,
}) => [
  if (today != null) ..._forDay(today, 0, settings, supplements, todayNotify),
  for (var i = 0; i < upcoming.length; i++) ..._forDay(upcoming[i], i + 1, settings, supplements, upcomingNotify?[i]),
];

/// Snoozed copies live above this id so a replan never cancels them.
const snoozeIdBase = 5000;

int snoozeIdFor(int id) => id >= snoozeIdBase ? id : id + snoozeIdBase;

/// The nudge paired with reminder [id], or null if [id] has none (or is a nudge).
int? nudgeIdFor(int id) {
  final base = id % snoozeIdBase;
  final local = base % 1000;
  if (local >= 100 && local < 400) return base + 300;
  if (local >= 600 && local < 700) return base + 100;
  return null;
}

/// [notify] lists the checkpoints that get a notification (null: all). A
/// supplement merged into a silent checkpoint fires alone at its own time.
List<ReminderSpec> _forDay(
  Plan plan,
  int slot,
  RefillSettings settings,
  Map<int, SupplementSpec> supplements,
  Set<int>? notify,
) {
  bool notifies(int i) => notify == null || notify.contains(i);
  final window = DayWindow(
    logicalDay: plan.logicalDay,
    wakeMinute: settings.wakeMinute,
    sleepMinute: settings.sleepMinute,
  );
  final base = slot * 1000;
  final key = dayKey(plan.logicalDay);
  final out = <ReminderSpec>[];

  final merged = <int, List<SupplementSpec>>{};
  for (final r in plan.supplements) {
    final sup = supplements[r.supplementId];
    final index = r.mergedCheckpointIndex;
    if (sup != null && index != null && notifies(index)) (merged[index] ??= []).add(sup);
  }

  void addWithNudge(int id, int nudgeId, DateTime at, ReminderPayload payload) {
    final actions = actionsFor(payload.kind);
    out
      ..add(ReminderSpec(id: id, at: at, title: payload.title, body: payload.body, payload: payload, actions: actions))
      ..add(
        ReminderSpec(
          id: nudgeId,
          at: at.add(nudgeDelay),
          title: payload.title,
          body: payload.body,
          payload: payload.asNudge(),
          actions: actions,
        ),
      );
  }

  for (var i = 0; i < plan.checkpoints.length; i++) {
    if (!notifies(i)) continue;
    final c = plan.checkpoints[i];
    final pills = merged[i] ?? const <SupplementSpec>[];
    final title = pills.isEmpty ? checkpointTitle(c) : '${checkpointTitle(c)} + ${pills.map((p) => p.name).join(', ')}';
    addWithNudge(
      base + 100 + i,
      base + 400 + i,
      c.at,
      ReminderPayload(
        kind: pills.isEmpty ? NotificationKind.checkpoint : NotificationKind.merged,
        dayKey: key,
        ref: i,
        scheduledAt: c.at,
        supplementIds: [for (final p in pills) p.id],
        snoozeMinutes: settings.snoozeMinutes,
        title: title,
        body: '${c.targetTotalMl} of ${settings.goalMl} ml by ${hhmm(c.at)}',
      ),
    );
  }

  var j = 0;
  for (final r in plan.supplements) {
    final index = r.mergedCheckpointIndex;
    if (index != null && notifies(index)) continue;
    final sup = supplements[r.supplementId];
    if (sup == null) continue;
    final at = index == null ? r.at : supplementFireTime(sup, window);
    addWithNudge(
      base + 600 + j,
      base + 700 + j,
      at,
      ReminderPayload(
        kind: NotificationKind.supplement,
        dayKey: key,
        ref: sup.id,
        scheduledAt: at,
        supplementIds: [sup.id],
        snoozeMinutes: settings.snoozeMinutes,
        title: '${sup.name} · ${sup.dose}',
        body:
            'Time for your ${sup.name}${switch (timingLabel(sup.timing)) {
              null => '',
              final t => ', $t',
            }}',
      ),
    );
    j++;
  }

  final end = plan.dayEndCheckAt;
  if (end != null) {
    const title = 'How full is your bottle?';
    const body = "Tap to log what's left before bed";
    out.add(
      ReminderSpec(
        id: base + 900,
        at: end,
        title: title,
        body: body,
        payload: ReminderPayload(
          kind: NotificationKind.dayEnd,
          dayKey: key,
          ref: 0,
          scheduledAt: end,
          title: title,
          body: body,
        ),
        actions: const [],
      ),
    );
  }
  return out;
}
