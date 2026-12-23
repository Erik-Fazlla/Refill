import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/core/planner.dart';
import 'package:refill/notify/reminder_specs.dart';

const settings = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);
DateTime t(int h, int m, [int d = 8]) => DateTime(2026, 12, d, h, m);
const vitD = SupplementSpec(
  id: 7,
  name: 'Vitamin D',
  dose: '1000 IU',
  minuteOfDay: 600,
  weekdays: {1, 2, 3, 4, 5, 6, 7},
);

Plan dayPlan({int d = 8, List<SupplementReminder> sups = const [], DateTime? dayEnd}) => Plan(
  logicalDay: DateTime(2026, 12, d),
  checkpoints: [
    Checkpoint(at: t(10, 13, d), targetTotalMl: 375, targetLevel: 0.5),
    Checkpoint(at: t(12, 56, d), targetTotalMl: 750, targetLevel: 0.0),
  ],
  supplements: sups,
  dayEndCheckAt: dayEnd,
  projectedTotalMl: 750,
  goalReached: false,
);

List<ReminderSpec> build({Plan? today, Plan? tomorrow}) => buildReminders(
  today: today,
  upcoming: [tomorrow ?? dayPlan(d: 9), dayPlan(d: 10)],
  settings: settings,
  supplements: {vitD.id: vitD},
);

void main() {
  test('checkpoints get water actions and a nudge 20 minutes later', () {
    final specs = build(today: dayPlan());
    final first = specs.firstWhere((s) => s.id == 100);
    expect(first.at, t(10, 13));
    expect(first.title, 'Drink down to ½');
    expect(first.body, '375 of 2000 ml by 10:13');
    expect(first.actions, [ReminderAction.emptied, ReminderAction.half, ReminderAction.later]);
    expect(first.payload.kind, NotificationKind.checkpoint);
    expect(first.payload.dayKey, 20261208);
    final nudge = specs.firstWhere((s) => s.id == 400);
    expect(nudge.at, t(10, 33));
    expect(nudge.payload.isNudge, isTrue);
    expect(nudge.payload.scheduledAt, t(10, 13)); // same dedupe key as the original
    expect(specs.firstWhere((s) => s.id == 101).title, 'Finish your bottle');
  });

  test('merged supplement joins the checkpoint with a Taken button', () {
    final specs = build(
      today: dayPlan(sups: [SupplementReminder(supplementId: 7, at: t(10, 13), mergedCheckpointIndex: 0)]),
    );
    final merged = specs.firstWhere((s) => s.id == 100);
    expect(merged.title, 'Drink down to ½ + Vitamin D');
    expect(merged.payload.kind, NotificationKind.merged);
    expect(merged.payload.supplementIds, [7]);
    expect(merged.actions, [ReminderAction.emptied, ReminderAction.half, ReminderAction.taken]);
    expect(specs.where((s) => s.id == 600), isEmpty);
  });

  test('standalone supplement gets Taken/Skip and a nudge', () {
    final specs = build(
      today: dayPlan(sups: [SupplementReminder(supplementId: 7, at: t(8, 0))]),
    );
    final pill = specs.firstWhere((s) => s.id == 600);
    expect(pill.title, 'Vitamin D · 1000 IU');
    expect(pill.actions, [ReminderAction.taken, ReminderAction.skip]);
    expect(pill.payload.supplementIds, [7]);
    expect(specs.firstWhere((s) => s.id == 700).at, t(8, 20));
  });

  test('day-end check has no buttons', () {
    final specs = build(today: dayPlan(dayEnd: t(22, 30)));
    final end = specs.firstWhere((s) => s.id == 900);
    expect(end.actions, isEmpty);
    expect(end.payload.kind, NotificationKind.dayEnd);
  });

  test('tomorrow uses slot 1 ids; no today plan means only tomorrow', () {
    final specs = build(today: null);
    expect(specs.map((s) => s.id), everyElement(greaterThanOrEqualTo(1000)));
    expect(specs.map((s) => s.id), containsAll([1100, 1101, 1400, 1401, 2100, 2400]));
  });

  test('a nudge belongs to its own reminder, whatever its id', () {
    final specs = build(today: dayPlan());
    ReminderPayload p(int id) => specs.firstWhere((s) => s.id == id).payload;
    expect(sameReminder(p(100), p(400)), isTrue);
    expect(sameReminder(p(100), p(401)), isFalse);
    expect(sameReminder(p(100), p(1100)), isFalse);
  });

  test('snooze ids', () {
    expect(snoozeIdFor(100), 5100);
    expect(snoozeIdFor(5100), 5100);
  });

  test('payload survives encode/decode with db path and texts', () {
    final p = ReminderPayload(
      kind: NotificationKind.merged,
      dayKey: 20261208,
      ref: 2,
      scheduledAt: t(10, 13),
      supplementIds: const [7, 9],
      isNudge: true,
      snoozeMinutes: 15,
      title: 'T',
      body: 'B',
    ).withDbPath('/data/refill.sqlite');
    final back = ReminderPayload.tryDecode(p.encode())!;
    expect(
      [
        back.kind,
        back.dayKey,
        back.ref,
        back.scheduledAt,
        back.supplementIds,
        back.isNudge,
        back.snoozeMinutes,
        back.title,
        back.body,
        back.dbPath,
      ],
      [
        NotificationKind.merged,
        20261208,
        2,
        t(10, 13),
        [7, 9],
        true,
        15,
        'T',
        'B',
        '/data/refill.sqlite',
      ],
    );
    expect(ReminderPayload.tryDecode('not json'), isNull);
    expect(ReminderPayload.tryDecode(null), isNull);
  });

  test('action ids map back', () {
    expect(ReminderAction.fromId('half'), ReminderAction.half);
    expect(ReminderAction.fromId(null), isNull);
    expect(ReminderAction.fromId('nope'), isNull);
  });
}
