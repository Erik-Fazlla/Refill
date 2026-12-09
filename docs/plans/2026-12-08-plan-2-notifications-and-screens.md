# Refill — Plan 2: Notifications and Screens Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans (Erik's choice: inline, one review at the end). Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Turn the Plan 1 engine into the finished v1 app: real Android notifications with working buttons while the app is closed, and all five screens in the approved visual direction. Ends with a device check on Erik's Xiaomi, one independent review, and a portfolio README.

**Architecture:** Plan 1's pipeline stays the single write path. The engine now produces a list of `ReminderSpec`s (pure Dart, tested) for today and tomorrow, and `LocalReminderScheduler` just executes them with `flutter_local_notifications`. Notification buttons run in a background isolate that opens its own connection to the SQLite file (its path travels in the notification payload), writes through the same engine inside a transaction with a dedupe claim, then replans. The UI is plain Flutter with a small `AppScope` (InheritedWidget) holding repository, engine and platform services, and a `Loader` widget that reloads on a refresh tick.

**Tech Stack:** Flutter 3.44, drift (existing), flutter_local_notifications ^19.5.0 and timezone ^0.10.1 (same versions PersonalOS runs on this Xiaomi), path_provider, path, sqlite3, Inter font (bundled, offline).

**Spec:** `docs/specs/2026-12-08-refill-design.md`. **Plan 1:** `docs/plans/2026-12-08-plan-1-core-engine.md` (its "Review outcome" items a–e are covered here).

**Visual direction (approved 2026-12-08):** Layout A "marked bottle" with B's timeline below it. Palette 1 "Fresh": white, clean blue water, Inter. Dark mode follows the system.

**Conventions:** as Plan 1. Commands run from `D:\Projects\Owned\Refill`. Work on branch `plan-2-notifications-and-screens`. Every commit ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

**Deviations from the spec (deliberate, YAGNI):**
- No Riverpod: an `InheritedWidget` plus a refresh counter covers five screens without another dependency.
- No fl_chart: history bars are plain widgets.
- Units are ml only (no oz) in v1.
- Settings self-check shows permission and exact-alarm status, Xiaomi shortcuts and a test notification; it does not count missed reminders.
- Tomorrow's full plan is scheduled too, not only its first checkpoint (Plan 1 review item b). Fits Android easily; on iOS (later) the 64-notification cap needs a trim.

---

## File structure

| File | Responsibility |
|---|---|
| `lib/core/models.dart` (modify) | `RefillSettings` gains `remindersEnabled`, `quietUntil`, `copyWith` |
| `lib/core/day_window.dart` (modify) | `dayFromKey()` |
| `lib/core/planner.dart` (modify) | `Plan.logicalDay`, public `supplementFireTime()` |
| `lib/core/labels.dart` | Display strings: times, levels, checkpoint titles, pace, weekdays, goal suggestion |
| `lib/core/history.dart` | `goalStreak()` |
| `lib/data/refill_repository.dart` (modify) | flags in settings, `transaction`, `claimAnswer`, `dailyTotals`, `updateSupplement` |
| `lib/data/database_file.dart` | `defaultDbPath()`, `openRefillFile()` (WAL + busy timeout) |
| `lib/notify/reminder_specs.dart` | `ReminderAction`, `ReminderPayload`, `ReminderSpec`, `buildReminders()` (pure) |
| `lib/engine/reminder_scheduler.dart` (modify) | interface: `apply(List<ReminderSpec>)`, `showGoalReached()` |
| `lib/engine/refill_engine.dart` (rewrite) | `snapshot()`, today+tomorrow replan, pause/disable, `handleAction()` with dedupe + transaction, goal-reached once |
| `lib/engine/action_runner.dart` | `runActionWithRetry()` |
| `lib/notify/local_reminder_scheduler.dart` | plugin wrapper, snooze, background entry point |
| `lib/notify/platform_services.dart` | permissions, Xiaomi shortcuts, test notification |
| `android/app/src/main/kotlin/dev/erikfazlla/refill/MainActivity.kt` | `refill/device` method channel |
| `lib/ui/theme.dart`, `lib/ui/bottle_gauge.dart`, `lib/ui/loader.dart`, `lib/ui/dialogs.dart` | Shared UI |
| `lib/app/app_scope.dart`, `lib/app/refill_app.dart` | Services scope, root, home shell |
| `lib/features/onboarding/onboarding_screen.dart` | 4-step onboarding |
| `lib/features/today/timeline.dart`, `today_screen.dart`, `day_end_sheet.dart` | Today |
| `lib/features/supplements/supplements_screen.dart` | List + edit sheet |
| `lib/features/history/history_screen.dart` | 7/30-day bars, streak |
| `lib/features/settings/settings_screen.dart` | Settings + reliability |
| `lib/main.dart` (rewrite) | Wiring, launch handling |
| `test/support/fake_scheduler.dart` (modify), `test/support/fake_platform.dart`, `test/support/app_harness.dart` | Test doubles |

---

### Task 1: Dependencies, Android config, font, notification icon

**Files:** `pubspec.yaml`, `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/drawable/ic_stat_drop.xml`, `android/app/src/main/res/raw/keep.xml`, `assets/fonts/*`

- [ ] **Step 1: Branch and dependencies**

```powershell
git checkout -b plan-2-notifications-and-screens
flutter pub add flutter_local_notifications:^19.5.0 timezone:^0.10.1 path_provider path sqlite3
```

Expected: `Changed N dependencies!`

- [ ] **Step 2: Bundle Inter (needs Erik's OK to download)**

Ask Erik before downloading. Source: the latest release zip at https://github.com/rsms/inter/releases (SIL Open Font Licence). Extract into a new empty folder in the scratchpad, then copy `Inter-Regular.ttf`, `Inter-Medium.ttf`, `Inter-SemiBold.ttf` (static TTFs, under `extras/ttf/` in Inter 4.x) and `LICENSE.txt` (rename to `OFL.txt`) into `assets/fonts/`.

In `pubspec.yaml`, under `flutter:` (keep `uses-material-design: true`), add:

```yaml
  fonts:
    - family: Inter
      fonts:
        - asset: assets/fonts/Inter-Regular.ttf
        - asset: assets/fonts/Inter-Medium.ttf
          weight: 500
        - asset: assets/fonts/Inter-SemiBold.ttf
          weight: 600
```

- [ ] **Step 3: Desugaring (required by flutter_local_notifications)**

In `android/app/build.gradle.kts`, change `compileOptions` to:

```kotlin
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }
```

and append at the end of the file:

```kotlin
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
```

- [ ] **Step 4: Manifest (copied from PersonalOS, proven on this phone)**

In `android/app/src/main/AndroidManifest.xml`, directly after `<manifest ...>`:

```xml
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM"/>
```

Inside `<application ...>`, before the `flutterEmbedding` meta-data:

```xml
        <receiver
            android:name="com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver"
            android:exported="false" />
        <receiver
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver"
            android:exported="false" />
        <receiver
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver"
            android:exported="false">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON"/>
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
```

Also set `android:label="Refill"` on `<application>`.

- [ ] **Step 5: Status-bar icon**

`android/app/src/main/res/drawable/ic_stat_drop.xml`:

```xml
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFFFF"
        android:pathData="M12,2C12,2 5,10.2 5,14.5A7,7 0,0 0,19 14.5C19,10.2 12,2 12,2Z"/>
</vector>
```

`android/app/src/main/res/raw/keep.xml` (stops release shrinking from deleting an icon only referenced by name):

```xml
<?xml version="1.0" encoding="utf-8"?>
<resources xmlns:tools="http://schemas.android.com/tools"
    tools:keep="@drawable/ic_stat_drop" />
```

- [ ] **Step 6: Verify and commit**

Run: `flutter analyze` → `No issues found!`; `flutter build apk --debug` → `Built build\app\outputs\flutter-apk\app-debug.apk`.

```powershell
git add -A
git commit -m "chore: notification deps, Android config, Inter font, status icon" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Core additions — settings flags, labels, streak, plan day

**Files:** modify `lib/core/models.dart`, `lib/core/day_window.dart`, `lib/core/planner.dart`; create `lib/core/labels.dart`, `lib/core/history.dart`; tests `test/core/labels_test.dart`, `test/core/history_test.dart`, `test/core/day_window_test.dart` (append)

- [ ] **Step 1: Write failing tests**

`test/core/labels_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/labels.dart';
import 'package:refill/core/planner.dart';

Checkpoint cp(double level) =>
    Checkpoint(at: DateTime(2026, 12, 8, 10, 13), targetTotalMl: 375, targetLevel: level);

Plan plan({bool reached = false, int projected = 2000, int checkpoints = 1}) => Plan(
      logicalDay: DateTime(2026, 12, 8),
      checkpoints: [for (var i = 0; i < checkpoints; i++) cp(0.5)],
      supplements: const [],
      dayEndCheckAt: null,
      projectedTotalMl: projected,
      goalReached: reached,
    );

void main() {
  test('hhmm pads and minuteLabel converts minutes of day', () {
    expect(hhmm(DateTime(2026, 12, 8, 7, 5)), '07:05');
    expect(minuteLabel(1380), '23:00');
  });

  test('levelLabel uses fractions, empty and full', () {
    expect(levelLabel(0.0), 'empty');
    expect(levelLabel(0.25), '¼');
    expect(levelLabel(0.5), '½');
    expect(levelLabel(0.75), '¾');
    expect(levelLabel(1.0), 'full');
    expect(levelLabel(1 / 3), '33%');
  });

  test('checkpointTitle', () {
    expect(checkpointTitle(cp(0.0)), 'Finish your bottle');
    expect(checkpointTitle(cp(0.5)), 'Drink down to ½');
  });

  test('paceText', () {
    expect(paceText(plan(reached: true), 2000), 'Goal reached');
    expect(paceText(plan(), 2000), 'On track');
    expect(paceText(plan(projected: 1700), 2000), 'On track for 1.7 L');
    expect(paceText(plan(projected: 1200, checkpoints: 0), 2000), '1.2 L today');
  });

  test('weekday labels', () {
    expect(weekdayName(DateTime(2026, 12, 8)), 'Tuesday');
    expect(weekdaysLabel({1, 2, 3, 4, 5, 6, 7}), 'Every day');
    expect(weekdaysLabel({1, 2, 3, 4, 5}), 'Weekdays');
    expect(weekdaysLabel({5, 1}), 'Mon, Fri');
  });

  test('goal suggestion is 33 ml per kg rounded to 50', () {
    expect(suggestGoalMl(70), 2300);
    expect(suggestGoalMl(60), 2000);
  });
}
```

`test/core/history_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/day_window.dart';
import 'package:refill/core/history.dart';

void main() {
  final today = DateTime(2026, 12, 8);
  int k(int day) => dayKey(DateTime(2026, 12, day));

  test('counts today when reached, then backwards', () {
    expect(goalStreak({k(8): 2000, k(7): 2100, k(6): 2000, k(5): 500}, 2000, today), 3);
  });

  test('today not reached yet does not break the streak', () {
    expect(goalStreak({k(8): 300, k(7): 2000, k(6): 2000}, 2000, today), 2);
  });

  test('no history is zero', () {
    expect(goalStreak({}, 2000, today), 0);
  });

  test('crosses a month boundary', () {
    final jan1 = DateTime(2027, 1, 1);
    expect(goalStreak({dayKey(jan1): 2000, dayKey(DateTime(2026, 12, 31)): 2000}, 2000, jan1), 2);
  });
}
```

Append to `test/core/day_window_test.dart` inside `main()`:

```dart
  test('dayKey and dayFromKey round-trip', () {
    expect(dayKey(DateTime(2026, 12, 8)), 20261208);
    expect(dayFromKey(20261208), DateTime(2026, 12, 8));
  });
```

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/core`
Expected: FAIL (missing `labels.dart`, `history.dart`, `dayFromKey`, `Plan.logicalDay`).

- [ ] **Step 3: Implement**

`lib/core/day_window.dart`, add after `dayKey`:

```dart
DateTime dayFromKey(int key) => DateTime(key ~/ 10000, key ~/ 100 % 100, key % 100);
```

`lib/core/models.dart`, replace the `RefillSettings` class with:

```dart
/// User settings the planner needs. Times are minutes from midnight.
class RefillSettings {
  const RefillSettings({
    required this.bottleMl,
    required this.goalMl,
    required this.wakeMinute,
    required this.sleepMinute,
    this.snoozeMinutes = 30,
    this.remindersEnabled = true,
    this.quietUntil,
  });

  final int bottleMl;
  final int goalMl;
  final int wakeMinute;
  final int sleepMinute;
  final int snoozeMinutes;
  final bool remindersEnabled;

  /// Today's reminders are paused until this instant ("Pause for today").
  final DateTime? quietUntil;

  RefillSettings copyWith({
    int? bottleMl,
    int? goalMl,
    int? wakeMinute,
    int? sleepMinute,
    int? snoozeMinutes,
    bool? remindersEnabled,
    DateTime? quietUntil,
    bool clearQuiet = false,
  }) =>
      RefillSettings(
        bottleMl: bottleMl ?? this.bottleMl,
        goalMl: goalMl ?? this.goalMl,
        wakeMinute: wakeMinute ?? this.wakeMinute,
        sleepMinute: sleepMinute ?? this.sleepMinute,
        snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
        remindersEnabled: remindersEnabled ?? this.remindersEnabled,
        quietUntil: clearQuiet ? null : (quietUntil ?? this.quietUntil),
      );
}
```

`lib/core/planner.dart`:
1. In `class Plan`, add `required this.logicalDay,` as the first constructor parameter and the field `final DateTime logicalDay;`.
2. In `buildPlan`'s `return Plan(`, add `logicalDay: input.logicalDay,` as the first argument.
3. Add above `const mergeWindowMinutes`:

```dart
/// When [sup] fires on [window]'s logical day: a time before wake time falls
/// on the next calendar date.
DateTime supplementFireTime(SupplementSpec sup, DayWindow window) => window.at(
    sup.minuteOfDay < window.wakeMinute ? sup.minuteOfDay + 1440 : sup.minuteOfDay);
```

4. In `_supplements`, replace

```dart
    final minute = sup.minuteOfDay < input.settings.wakeMinute
        ? sup.minuteOfDay + 1440
        : sup.minuteOfDay;
    final at = window.at(minute);
```

with

```dart
    final at = supplementFireTime(sup, window);
```

`lib/core/labels.dart`:

```dart
import 'planner.dart';

String hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

String minuteLabel(int minuteOfDay) => hhmm(DateTime(2000, 1, 1, 0, minuteOfDay));

String levelLabel(double level) {
  if (level < 0.01) return 'empty';
  if (level > 0.99) return 'full';
  for (final (value, label) in const [(0.25, '¼'), (0.5, '½'), (0.75, '¾')]) {
    if ((level - value).abs() < 0.01) return label;
  }
  return '${(level * 100).round()}%';
}

String checkpointTitle(Checkpoint c) =>
    c.targetLevel < 0.01 ? 'Finish your bottle' : 'Drink down to ${levelLabel(c.targetLevel)}';

String paceText(Plan plan, int goalMl) {
  final litres = (plan.projectedTotalMl / 1000).toStringAsFixed(1);
  if (plan.goalReached) return 'Goal reached';
  if (plan.checkpoints.isEmpty) return '$litres L today';
  if (plan.projectedTotalMl >= goalMl) return 'On track';
  return 'On track for $litres L';
}

const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

String weekdayName(DateTime d) => _days[d.weekday - 1];

String weekdaysLabel(Set<int> days) {
  if (days.length == 7) return 'Every day';
  if (days.length == 5 && days.containsAll(const {1, 2, 3, 4, 5})) return 'Weekdays';
  final sorted = days.toList()..sort();
  return [for (final d in sorted) _days[d - 1].substring(0, 3)].join(', ');
}

/// A common guide: about 33 ml per kg of body weight, rounded to 50 ml.
int suggestGoalMl(int weightKg) => (weightKg * 33 / 50).round() * 50;
```

`lib/core/history.dart`:

```dart
import 'day_window.dart';

/// Consecutive logical days at or above [goalMl], ending today (or yesterday
/// if today's goal isn't reached yet). [totals] is keyed by [dayKey].
int goalStreak(Map<int, int> totals, int goalMl, DateTime today) {
  var day = today;
  if ((totals[dayKey(day)] ?? 0) < goalMl) day = DateTime(day.year, day.month, day.day - 1);
  var streak = 0;
  while ((totals[dayKey(day)] ?? 0) >= goalMl) {
    streak++;
    day = DateTime(day.year, day.month, day.day - 1);
  }
  return streak;
}
```

- [ ] **Step 4: Run all tests**

Run: `flutter test`
Expected: `All tests passed!` (Plan 1 tests untouched except via `Plan.logicalDay`, which they don't construct).

- [ ] **Step 5: Commit**

```powershell
git add lib/core test/core
git commit -m "feat(core): settings flags, display labels, goal streak, plan day" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Repository additions

**Files:** modify `lib/data/refill_repository.dart`; test `test/data/refill_repository_test.dart` (append)

- [ ] **Step 1: Write failing tests** (append inside `main()`)

```dart
  test('settings flags round-trip', () async {
    final quiet = DateTime(2026, 12, 9, 7, 30);
    await repo.saveSettings(RefillSettings(
        bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380,
        remindersEnabled: false, quietUntil: quiet));
    final s = (await repo.loadSettings())!;
    expect(s.remindersEnabled, isFalse);
    expect(s.quietUntil, quiet);
    await repo.saveSettings(s.copyWith(remindersEnabled: true, clearQuiet: true));
    final s2 = (await repo.loadSettings())!;
    expect(s2.remindersEnabled, isTrue);
    expect(s2.quietUntil, isNull);
  });

  test('claimAnswer succeeds once per notification', () async {
    final at = DateTime(2026, 12, 8, 10, 13);
    final now = DateTime(2026, 12, 8, 10, 20);
    expect(await repo.claimAnswer(kind: NotificationKind.checkpoint, refId: 0, scheduledAt: at, at: now), isTrue);
    expect(await repo.claimAnswer(kind: NotificationKind.checkpoint, refId: 0, scheduledAt: at, at: now), isFalse);
    expect(await repo.claimAnswer(kind: NotificationKind.checkpoint, refId: 1, scheduledAt: at, at: now), isTrue);
  });

  test('transaction rolls back on error', () async {
    await expectLater(
      repo.transaction(() async {
        await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 9), ml: 300, source: IntakeSource.quick);
        throw StateError('boom');
      }),
      throwsStateError,
    );
    expect(await repo.consumedMl(day), 0);
  });

  test('dailyTotals groups by logical day within range', () async {
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 9), ml: 300, source: IntakeSource.quick);
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 10), ml: 200, source: IntakeSource.quick);
    await repo.addIntake(logicalDay: nextDay, at: DateTime(2026, 12, 9, 9), ml: 100, source: IntakeSource.quick);
    await repo.addIntake(logicalDay: DateTime(2026, 12, 1), at: DateTime(2026, 12, 1, 9), ml: 999, source: IntakeSource.quick);
    expect(await repo.dailyTotals(DateTime(2026, 12, 2), nextDay), {20261208: 500, 20261209: 100});
  });

  test('updateSupplement changes fields', () async {
    final id = await repo.addSupplement(name: 'Vit D', dose: '1', minuteOfDay: 540, weekdays: {1});
    await repo.updateSupplement(id: id, name: 'Vitamin D', dose: '1000 IU', minuteOfDay: 600, weekdays: {1, 2});
    final s = (await repo.activeSupplements()).single;
    expect([s.name, s.dose, s.minuteOfDay], ['Vitamin D', '1000 IU', 600]);
    expect(s.weekdays, {1, 2});
  });
```

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/data` → FAIL (missing methods/params).

- [ ] **Step 3: Implement** in `lib/data/refill_repository.dart`

Replace `loadSettings` / `saveSettings` with:

```dart
  Future<RefillSettings?> loadSettings() async {
    final row = await (_db.select(_db.settingsTable)..where((t) => t.id.equals(1)))
        .getSingleOrNull();
    if (row == null) return null;
    return RefillSettings(
      bottleMl: row.bottleMl,
      goalMl: row.goalMl,
      wakeMinute: row.wakeMinute,
      sleepMinute: row.sleepMinute,
      snoozeMinutes: row.snoozeMinutes,
      remindersEnabled: row.remindersEnabled,
      quietUntil: row.quietUntil,
    );
  }

  Future<void> saveSettings(RefillSettings s) =>
      _db.into(_db.settingsTable).insertOnConflictUpdate(SettingsTableCompanion.insert(
            id: const Value(1),
            bottleMl: s.bottleMl,
            goalMl: s.goalMl,
            wakeMinute: s.wakeMinute,
            sleepMinute: s.sleepMinute,
            snoozeMinutes: Value(s.snoozeMinutes),
            remindersEnabled: Value(s.remindersEnabled),
            quietUntil: Value(s.quietUntil),
          ));

  /// Runs [action] atomically: everything it writes is rolled back if it throws.
  Future<T> transaction<T>(Future<T> Function() action) => _db.transaction(action);

  /// Records that a notification was answered. False if it already was, so a
  /// double tap or a retried action never writes twice.
  Future<bool> claimAnswer({
    required NotificationKind kind,
    required int refId,
    required DateTime scheduledAt,
    required DateTime at,
  }) async {
    final existing = await (_db.select(_db.notificationLogs)
          ..where((t) =>
              t.kind.equalsValue(kind) & t.refId.equals(refId) & t.scheduledAt.equals(scheduledAt)))
        .getSingleOrNull();
    if (existing != null) return false;
    await _db.into(_db.notificationLogs).insert(NotificationLogsCompanion.insert(
          kind: kind,
          refId: Value(refId),
          scheduledAt: scheduledAt,
          answeredAt: Value(at),
        ));
    return true;
  }

  /// Total ml per logical day (keyed by [dayKey]) from [from] to [to] inclusive.
  Future<Map<int, int>> dailyTotals(DateTime from, DateTime to) async {
    final rows = await (_db.select(_db.intakeEntries)
          ..where((t) => t.logicalDay.isBetweenValues(dayKey(from), dayKey(to))))
        .get();
    final totals = <int, int>{};
    for (final r in rows) {
      totals[r.logicalDay] = (totals[r.logicalDay] ?? 0) + r.ml;
    }
    return totals;
  }

  Future<void> updateSupplement({
    required int id,
    required String name,
    required String dose,
    required int minuteOfDay,
    required Set<int> weekdays,
  }) =>
      (_db.update(_db.supplements)..where((t) => t.id.equals(id))).write(SupplementsCompanion(
        name: Value(name),
        dose: Value(dose),
        minuteOfDay: Value(minuteOfDay),
        weekdaysMask: Value(weekdaysToMask(weekdays)),
      ));
```

- [ ] **Step 4: Run tests** → `flutter test test/data` → `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/data test/data
git commit -m "feat(data): settings flags, answer claims, daily totals, supplement edits" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Reminder specs (pure)

**Files:** create `lib/notify/reminder_specs.dart`; test `test/notify/reminder_specs_test.dart`

Rules: ids are `slot*1000 + offset` (slot 0 = today, 1 = tomorrow). Checkpoint `i`: `100+i`, its nudge `400+i` at +20 min. Standalone supplement `j`: `600+j`, nudge `700+j`. Day-end check: `900`. Goal reached (shown, not scheduled): `950`. Test notification: `999`. Actions: water `[emptied, half, later]`; water+pill `[emptied, half, taken]`; pill `[taken, skip]`; day-end none (tap opens the app). Android shows at most 3 buttons.

- [ ] **Step 1: Write the failing test**

`test/notify/reminder_specs_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/core/planner.dart';
import 'package:refill/notify/reminder_specs.dart';

const settings = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);
DateTime t(int h, int m, [int d = 8]) => DateTime(2026, 12, d, h, m);
const vitD = SupplementSpec(id: 7, name: 'Vitamin D', dose: '1000 IU', minuteOfDay: 600, weekdays: {1, 2, 3, 4, 5, 6, 7});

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
      tomorrow: tomorrow ?? dayPlan(d: 9),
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
    final specs = build(today: dayPlan(sups: [SupplementReminder(supplementId: 7, at: t(10, 13), mergedCheckpointIndex: 0)]));
    final merged = specs.firstWhere((s) => s.id == 100);
    expect(merged.title, 'Drink down to ½ + Vitamin D');
    expect(merged.payload.kind, NotificationKind.merged);
    expect(merged.payload.supplementIds, [7]);
    expect(merged.actions, [ReminderAction.emptied, ReminderAction.half, ReminderAction.taken]);
    expect(specs.where((s) => s.id == 600), isEmpty);
  });

  test('standalone supplement gets Taken/Skip and a nudge', () {
    final specs = build(today: dayPlan(sups: [SupplementReminder(supplementId: 7, at: t(8, 0))]));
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
    expect(specs.map((s) => s.id), containsAll([1100, 1101, 1400, 1401]));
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
    expect([back.kind, back.dayKey, back.ref, back.scheduledAt, back.supplementIds, back.isNudge, back.snoozeMinutes, back.title, back.body, back.dbPath],
        [NotificationKind.merged, 20261208, 2, t(10, 13), [7, 9], true, 15, 'T', 'B', '/data/refill.sqlite']);
    expect(ReminderPayload.tryDecode('not json'), isNull);
    expect(ReminderPayload.tryDecode(null), isNull);
  });

  test('action ids map back', () {
    expect(ReminderAction.fromId('half'), ReminderAction.half);
    expect(ReminderAction.fromId(null), isNull);
    expect(ReminderAction.fromId('nope'), isNull);
  });
}
```

- [ ] **Step 2: Run to verify it fails** → `flutter test test/notify` → FAIL (missing file).

- [ ] **Step 3: Implement** `lib/notify/reminder_specs.dart`:

```dart
import 'dart:convert';

import '../core/day_window.dart';
import '../core/labels.dart';
import '../core/models.dart';
import '../core/planner.dart';

const nudgeDelay = Duration(minutes: 20);
const goalReachedId = 950;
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
List<ReminderSpec> buildReminders({
  required Plan? today,
  required Plan tomorrow,
  required RefillSettings settings,
  required Map<int, SupplementSpec> supplements,
}) =>
    [
      if (today != null) ..._forDay(today, 0, settings, supplements),
      ..._forDay(tomorrow, 1, settings, supplements),
    ];

List<ReminderSpec> _forDay(
  Plan plan,
  int slot,
  RefillSettings settings,
  Map<int, SupplementSpec> supplements,
) {
  final base = slot * 1000;
  final key = dayKey(plan.logicalDay);
  final out = <ReminderSpec>[];

  final merged = <int, List<SupplementSpec>>{};
  for (final r in plan.supplements) {
    final sup = supplements[r.supplementId];
    final index = r.mergedCheckpointIndex;
    if (sup != null && index != null) (merged[index] ??= []).add(sup);
  }

  void addWithNudge(int id, int nudgeId, DateTime at, ReminderPayload payload) {
    final actions = actionsFor(payload.kind);
    out
      ..add(ReminderSpec(id: id, at: at, title: payload.title, body: payload.body, payload: payload, actions: actions))
      ..add(ReminderSpec(
          id: nudgeId,
          at: at.add(nudgeDelay),
          title: payload.title,
          body: payload.body,
          payload: payload.asNudge(),
          actions: actions));
  }

  for (var i = 0; i < plan.checkpoints.length; i++) {
    final c = plan.checkpoints[i];
    final pills = merged[i] ?? const <SupplementSpec>[];
    final title = pills.isEmpty
        ? checkpointTitle(c)
        : '${checkpointTitle(c)} + ${pills.map((p) => p.name).join(', ')}';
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
    if (r.mergedCheckpointIndex != null) continue;
    final sup = supplements[r.supplementId];
    if (sup == null) continue;
    addWithNudge(
      base + 600 + j,
      base + 700 + j,
      r.at,
      ReminderPayload(
        kind: NotificationKind.supplement,
        dayKey: key,
        ref: sup.id,
        scheduledAt: r.at,
        supplementIds: [sup.id],
        snoozeMinutes: settings.snoozeMinutes,
        title: '${sup.name} · ${sup.dose}',
        body: 'Time for your ${sup.name}',
      ),
    );
    j++;
  }

  final end = plan.dayEndCheckAt;
  if (end != null) {
    const title = 'How full is your bottle?';
    const body = "Tap to log what's left before bed";
    out.add(ReminderSpec(
      id: base + 900,
      at: end,
      title: title,
      body: body,
      payload: ReminderPayload(
          kind: NotificationKind.dayEnd, dayKey: key, ref: 0, scheduledAt: end, title: title, body: body),
      actions: const [],
    ));
  }
  return out;
}
```

- [ ] **Step 4: Run tests** → `flutter test test/notify` → `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/notify/reminder_specs.dart test/notify
git commit -m "feat(notify): pure reminder specs and payload" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: Engine v2

**Files:** modify `lib/engine/reminder_scheduler.dart`; rewrite `lib/engine/refill_engine.dart`; create `lib/engine/action_runner.dart`; modify `test/support/fake_scheduler.dart`; rewrite `test/engine/refill_engine_test.dart`

Covers Plan 1 review items a (dedupe + transaction, retry), b (tomorrow), c (goal reached once), d (payload day).

- [ ] **Step 1: New interface and fake**

`lib/engine/reminder_scheduler.dart`:

```dart
import '../notify/reminder_specs.dart';

/// Executes reminder specs as OS notifications. Implemented by
/// LocalReminderScheduler; tests use a fake.
abstract interface class ReminderScheduler {
  /// Replace every pending Refill reminder with [specs].
  Future<void> apply(List<ReminderSpec> specs);

  /// Show the once-a-day "goal reached" notification now.
  Future<void> showGoalReached();
}
```

`test/support/fake_scheduler.dart`:

```dart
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
}
```

- [ ] **Step 2: Rewrite the engine test (failing)**

`test/engine/refill_engine_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/bottle.dart';
import 'package:refill/core/models.dart';
import 'package:refill/data/database.dart';
import 'package:refill/data/refill_repository.dart';
import 'package:refill/engine/action_runner.dart';
import 'package:refill/engine/refill_engine.dart';
import 'package:refill/notify/reminder_specs.dart';

import '../support/fake_scheduler.dart';

void main() {
  late RefillDatabase db;
  late RefillRepository repo;
  late FakeScheduler scheduler;
  late DateTime now;
  late RefillEngine engine;
  final day = DateTime(2026, 12, 8);
  final nextDay = DateTime(2026, 12, 9);
  DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);
  const base = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);

  ReminderPayload payload({
    NotificationKind kind = NotificationKind.checkpoint,
    DateTime? forDay,
    List<int> sups = const [],
  }) =>
      ReminderPayload(
        kind: kind,
        dayKey: (forDay ?? day).year * 10000 + (forDay ?? day).month * 100 + (forDay ?? day).day,
        ref: 0,
        scheduledAt: t(10, 13),
        supplementIds: sups,
      );

  setUp(() async {
    db = RefillDatabase(NativeDatabase.memory());
    repo = RefillRepository(db);
    scheduler = FakeScheduler();
    now = t(7, 0);
    engine = RefillEngine(repo: repo, scheduler: scheduler, now: () => now);
    await repo.saveSettings(base);
  });
  tearDown(() => db.close());

  test('no settings: no plan, scheduler untouched', () async {
    final fresh = RefillDatabase(NativeDatabase.memory());
    final e = RefillEngine(repo: RefillRepository(fresh), scheduler: scheduler, now: () => now);
    expect(await e.replan(), isNull);
    expect(await e.snapshot(), isNull);
    expect(scheduler.applied, isEmpty);
    await fresh.close();
  });

  test('replan schedules today and tomorrow', () async {
    final plan = (await engine.replan())!;
    expect(plan.checkpoints, hasLength(5));
    expect(scheduler.lastIds, containsAll([100, 104, 400, 900, 1100, 1104, 1900]));
  });

  test('reminders disabled: nothing scheduled', () async {
    await repo.saveSettings(base.copyWith(remindersEnabled: false));
    await engine.replan();
    expect(scheduler.last, isEmpty);
  });

  test('paused today: only tomorrow scheduled', () async {
    await repo.saveSettings(base.copyWith(quietUntil: DateTime(2026, 12, 9, 7, 30)));
    await engine.replan();
    expect(scheduler.lastIds, everyElement(greaterThanOrEqualTo(1000)));
    expect(scheduler.lastIds, isNotEmpty);
  });

  test('half answer logs, lowers level, and replans from now', () async {
    now = t(10, 15);
    final plan = (await engine.answerBottle(BottleAnswer.half))!;
    expect(await repo.consumedMl(day), 375);
    expect(await repo.bottleLevel(day), 0.5);
    expect(plan.checkpoints.first.at.isAfter(now), isTrue);
    expect(plan.checkpoints.last.targetTotalMl, 2000);
  });

  test('empty answer logs what was left and assumes a refill', () async {
    now = t(10, 15);
    await engine.answerBottle(BottleAnswer.half);
    now = t(13, 0);
    await engine.answerBottle(BottleAnswer.empty);
    expect(await repo.consumedMl(day), 750);
    expect(await repo.bottleLevel(day), 1.0);
  });

  test('later writes nothing and does not replan', () async {
    expect(await engine.answerBottle(BottleAnswer.later), isNull);
    expect(await repo.consumedMl(day), 0);
    expect(scheduler.applied, isEmpty);
  });

  test('quick-add counts toward the goal but leaves the bottle level', () async {
    now = t(9, 0);
    final plan = (await engine.quickAdd(250))!;
    expect(await repo.consumedMl(day), 250);
    expect(await repo.bottleLevel(day), 1.0);
    expect(plan.checkpoints.last.targetTotalMl, 2000);
  });

  test('day-end level corrects the log', () async {
    now = t(22, 35);
    await engine.dayEndLevel(0.25);
    expect(await repo.consumedMl(day), 563);
    expect(await repo.bottleLevel(day), 0.25);
  });

  test('marking a supplement taken removes it from the plan', () async {
    final id = await repo.addSupplement(
        name: 'Vitamin D', dose: '1000 IU', minuteOfDay: 480, weekdays: {1, 2, 3, 4, 5, 6, 7});
    expect((await engine.replan())!.supplements, hasLength(1));
    final plan = (await engine.markSupplement(id, SupplementStatus.taken))!;
    expect(plan.supplements, isEmpty);
    expect(await repo.doneSupplementIds(day), {id});
  });

  test('entries after midnight count toward the previous logical day', () async {
    now = DateTime(2026, 12, 9, 0, 30);
    await engine.quickAdd(300);
    expect(await repo.consumedMl(day), 300);
  });

  test('reaching the goal empties the water plan and celebrates once', () async {
    now = t(20, 0);
    await engine.quickAdd(1900);
    expect(scheduler.goalReachedShown, 0);
    final plan = (await engine.quickAdd(200))!;
    expect(plan.goalReached, isTrue);
    expect(plan.checkpoints, isEmpty);
    expect(scheduler.goalReachedShown, 1);
    await engine.quickAdd(100);
    expect(scheduler.goalReachedShown, 1);
  });

  test('late day-end answer next morning is logged to the day it asked about', () async {
    now = DateTime(2026, 12, 9, 7, 10);
    await engine.dayEndLevel(0.25, logicalDay: day);
    expect(await repo.consumedMl(day), 563);
    expect(await repo.consumedMl(nextDay), 0);
  });

  test('late supplement tap is logged to the day it asked about', () async {
    final id = await repo.addSupplement(
        name: 'Magnesium', dose: '200 mg', minuteOfDay: 1320, weekdays: {1, 2, 3, 4, 5, 6, 7});
    now = DateTime(2026, 12, 9, 7, 10);
    await engine.markSupplement(id, SupplementStatus.taken, logicalDay: day);
    expect(await repo.doneSupplementIds(day), {id});
    expect(await repo.doneSupplementIds(nextDay), isEmpty);
  });

  group('handleAction', () {
    test('emptied logs once even if tapped twice', () async {
      now = t(10, 20);
      await engine.handleAction(payload(), ReminderAction.emptied);
      await engine.handleAction(payload(), ReminderAction.emptied);
      expect(await repo.consumedMl(day), 750);
    });

    test('answer for yesterday lands on yesterday', () async {
      now = DateTime(2026, 12, 9, 8, 0);
      await engine.handleAction(payload(), ReminderAction.half);
      expect(await repo.consumedMl(day), 375);
      expect(await repo.consumedMl(nextDay), 0);
    });

    test('taken on a merged reminder marks every supplement in it', () async {
      final a = await repo.addSupplement(name: 'A', dose: '1', minuteOfDay: 600, weekdays: {1, 2, 3, 4, 5, 6, 7});
      final b = await repo.addSupplement(name: 'B', dose: '1', minuteOfDay: 600, weekdays: {1, 2, 3, 4, 5, 6, 7});
      now = t(10, 20);
      await engine.handleAction(payload(kind: NotificationKind.merged, sups: [a, b]), ReminderAction.taken);
      expect(await repo.doneSupplementIds(day), {a, b});
      expect(await repo.consumedMl(day), 0);
    });

    test('skip marks the supplement skipped', () async {
      final a = await repo.addSupplement(name: 'A', dose: '1', minuteOfDay: 480, weekdays: {1, 2, 3, 4, 5, 6, 7});
      now = t(8, 5);
      await engine.handleAction(payload(kind: NotificationKind.supplement, sups: [a]), ReminderAction.skip);
      expect(await repo.doneSupplementIds(day), {a});
    });

    test('later is ignored by the engine (the scheduler snoozes)', () async {
      await engine.handleAction(payload(), ReminderAction.later);
      expect(await repo.consumedMl(day), 0);
      expect(scheduler.applied, isEmpty);
    });

    test('retry after a scheduler failure writes once and still replans', () async {
      now = t(10, 20);
      scheduler.failNextApply = true;
      await runActionWithRetry(engine, payload(), ReminderAction.emptied);
      expect(await repo.consumedMl(day), 750);
      expect(scheduler.applied, hasLength(1));
    });
  });

  test('snapshot lists today\'s supplements in time order with done flags', () async {
    final late = await repo.addSupplement(name: 'Late', dose: '1', minuteOfDay: 1260, weekdays: {1, 2, 3, 4, 5, 6, 7});
    final early = await repo.addSupplement(name: 'Early', dose: '1', minuteOfDay: 480, weekdays: {1, 2, 3, 4, 5, 6, 7});
    await repo.addSupplement(name: 'Monday only', dose: '1', minuteOfDay: 540, weekdays: {1});
    await repo.logSupplement(supplementId: early, logicalDay: day, status: SupplementStatus.taken, at: t(8, 1));
    final snap = (await engine.snapshot())!;
    expect(snap.supplements.map((s) => s.spec.id), [early, late]);
    expect(snap.supplements.map((s) => s.done), [true, false]);
    expect(snap.consumedMl, 0);
    expect(snap.bottleLevel, 1.0);
  });
}
```

Run: `flutter test test/engine` → FAIL (missing `snapshot`, `handleAction`, `action_runner.dart`, new scheduler interface).

- [ ] **Step 3: Implement**

`lib/engine/action_runner.dart`:

```dart
import '../notify/reminder_specs.dart';
import 'refill_engine.dart';

/// Runs a notification action, retrying once. Safe because the write and its
/// dedupe claim are one transaction: a retry never writes twice, and a failed
/// replan after a committed write is simply attempted again.
Future<void> runActionWithRetry(
  RefillEngine engine,
  ReminderPayload payload,
  ReminderAction action,
) async {
  try {
    await engine.handleAction(payload, action);
  } catch (_) {
    await engine.handleAction(payload, action);
  }
}
```

`lib/engine/refill_engine.dart` (full replacement):

```dart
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
```

- [ ] **Step 4: Run all tests** → `flutter test` → `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/engine test/engine test/support
git commit -m "feat(engine): today+tomorrow reminders, deduped actions, goal reached once" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: Database file, local scheduler, platform services

**Files:** create `lib/data/database_file.dart`, `lib/notify/local_reminder_scheduler.dart`, `lib/notify/platform_services.dart`; modify `lib/data/database.dart` (remove `open()` factory and the `drift_flutter` import)

This is the plugin boundary: no unit tests here (the device check in Task 15 proves it). Keep logic out of these files.

- [ ] **Step 1: Database file**

In `lib/data/database.dart` delete the `factory RefillDatabase.open()` (and its doc comment) and the `import 'package:drift_flutter/drift_flutter.dart';` line. Keep `drift_flutter` in `pubspec.yaml`: it bundles the SQLite library for Android.

`lib/data/database_file.dart`:

```dart
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' show Database;

/// Where the app keeps its database. The path also travels in notification
/// payloads, so button handlers can open it without plugins.
Future<String> defaultDbPath() async =>
    p.join((await getApplicationSupportDirectory()).path, 'refill.sqlite');

/// Opens the database file. WAL plus a busy timeout let the app and a
/// notification-button isolate write to the same file safely.
QueryExecutor openRefillFile(String path, {bool background = true}) {
  void setup(Database raw) {
    raw.execute('PRAGMA journal_mode = WAL;');
    raw.execute('PRAGMA busy_timeout = 5000;');
  }

  final file = File(path);
  return background
      ? NativeDatabase.createInBackground(file, setup: setup)
      : NativeDatabase(file, setup: setup);
}
```

- [ ] **Step 2: Local scheduler**

`lib/notify/local_reminder_scheduler.dart`:

```dart
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../data/database.dart';
import '../data/database_file.dart';
import '../data/refill_repository.dart';
import '../engine/action_runner.dart';
import '../engine/refill_engine.dart';
import '../engine/reminder_scheduler.dart';
import 'reminder_specs.dart';

const reminderChannelId = 'reminders';

/// Button presses while the app may not be running. Opens its own database
/// connection from the path in the payload; never crashes the isolate.
@pragma('vm:entry-point')
Future<void> refillActionInBackground(NotificationResponse response) async {
  try {
    final payload = ReminderPayload.tryDecode(response.payload);
    final action = ReminderAction.fromId(response.actionId);
    if (payload == null || action == null || payload.dbPath.isEmpty) return;
    final scheduler = LocalReminderScheduler(FlutterLocalNotificationsPlugin(), dbPath: payload.dbPath);
    if (action == ReminderAction.later) {
      await scheduler.snooze(response.id, payload);
      return;
    }
    final db = RefillDatabase(openRefillFile(payload.dbPath, background: false));
    try {
      await runActionWithRetry(
          RefillEngine(repo: RefillRepository(db), scheduler: scheduler), payload, action);
    } finally {
      await db.close();
    }
  } catch (_) {
    // A lost answer is replanned on next app open; never crash here.
  }
}

class LocalReminderScheduler implements ReminderScheduler {
  LocalReminderScheduler(this._plugin, {required this.dbPath});

  final FlutterLocalNotificationsPlugin _plugin;
  final String dbPath;

  static Future<void> initialize(
    FlutterLocalNotificationsPlugin plugin, {
    required void Function(NotificationResponse) onResponse,
  }) async {
    await plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_drop'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: onResponse,
      onDidReceiveBackgroundNotificationResponse: refillActionInBackground,
    );
    await plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(const AndroidNotificationChannel(
          reminderChannelId,
          'Reminders',
          description: 'Water and supplement reminders',
          importance: Importance.high,
        ));
  }

  static NotificationDetails details(List<ReminderAction> actions) => NotificationDetails(
        android: AndroidNotificationDetails(
          reminderChannelId,
          'Reminders',
          channelDescription: 'Water and supplement reminders',
          importance: Importance.high,
          priority: Priority.high,
          actions: [for (final a in actions) AndroidNotificationAction(a.name, a.label)],
        ),
        iOS: const DarwinNotificationDetails(),
      );

  @override
  Future<void> apply(List<ReminderSpec> specs) async {
    for (final pending in await _plugin.pendingNotificationRequests()) {
      await _plugin.cancel(pending.id);
    }
    final exact = await _canExact();
    final now = DateTime.now();
    for (final spec in specs) {
      if (spec.at.isAfter(now)) await _schedule(spec, exact);
    }
  }

  @override
  Future<void> showGoalReached() => _plugin.show(
        goalReachedId,
        'Goal reached',
        'You hit your water goal for today.',
        details(const []),
      );

  /// "Later": the same reminder again after the snooze length, same id.
  Future<void> snooze(int? id, ReminderPayload payload) async => _schedule(
        ReminderSpec(
          id: id ?? 990,
          at: DateTime.now().add(Duration(minutes: payload.snoozeMinutes)),
          title: payload.title,
          body: payload.body,
          payload: payload,
          actions: actionsFor(payload.kind),
        ),
        await _canExact(),
      );

  Future<void> _schedule(ReminderSpec spec, bool exact) => _plugin.zonedSchedule(
        spec.id,
        spec.title,
        spec.body,
        // Duration-from-now anchoring in UTC (PersonalOS pattern): no timezone
        // database or plugin needed, correct across DST.
        tz.TZDateTime.now(tz.UTC).add(spec.at.difference(DateTime.now())),
        details(spec.actions),
        androidScheduleMode:
            exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: spec.payload.withDbPath(dbPath).encode(),
      );

  Future<bool> _canExact() async =>
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.canScheduleExactNotifications() ??
      true;
}
```

- [ ] **Step 3: Platform services**

`lib/notify/platform_services.dart`:

```dart
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'local_reminder_scheduler.dart';
import 'reminder_specs.dart';

/// Phone-level things the UI needs. A fake replaces this in widget tests.
abstract interface class PlatformServices {
  Future<bool> notificationsAllowed();
  Future<bool> requestNotifications();
  Future<bool> exactAllowed();
  Future<bool> requestExact();
  Future<bool> isXiaomi();
  Future<void> openAutostart();
  Future<void> openBatterySettings();
  Future<void> sendTestNotification();
}

class DevicePlatformServices implements PlatformServices {
  DevicePlatformServices(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;
  static const _channel = MethodChannel('refill/device');

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<bool> notificationsAllowed() async => await _android?.areNotificationsEnabled() ?? true;

  @override
  Future<bool> requestNotifications() async => await _android?.requestNotificationsPermission() ?? true;

  @override
  Future<bool> exactAllowed() async => await _android?.canScheduleExactNotifications() ?? true;

  @override
  Future<bool> requestExact() async => await _android?.requestExactAlarmsPermission() ?? true;

  @override
  Future<bool> isXiaomi() async {
    try {
      final maker = (await _channel.invokeMethod<String>('manufacturer'))?.toLowerCase();
      return const {'xiaomi', 'redmi', 'poco'}.contains(maker);
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> openAutostart() => _channel.invokeMethod<bool>('openAutostart');

  @override
  Future<void> openBatterySettings() => _channel.invokeMethod<bool>('openBatterySettings');

  @override
  Future<void> sendTestNotification() => _plugin.show(
        testNotificationId,
        'Refill test',
        'Reminders work on this phone.',
        LocalReminderScheduler.details(const []),
      );
}
```

- [ ] **Step 4: Verify and commit**

Run: `flutter analyze` → `No issues found!`; `flutter test` → all pass.

```powershell
git add lib
git commit -m "feat(notify): local scheduler, background actions, platform services" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 7: Android method channel

**Files:** replace `android/app/src/main/kotlin/dev/erikfazlla/refill/MainActivity.kt` (check the generated path first: `git ls-files android | grep MainActivity`)

- [ ] **Step 1: Implement**

```kotlin
package dev.erikfazlla.refill

import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "refill/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "manufacturer" -> result.success(Build.MANUFACTURER)
                    "openAutostart" -> result.success(
                        tryStart(Intent().setComponent(ComponentName(
                            "com.miui.securitycenter",
                            "com.miui.permcenter.autostart.AutoStartManagementActivity"))) || openAppDetails())
                    "openBatterySettings" -> result.success(
                        tryStart(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)) || openAppDetails())
                    else -> result.notImplemented()
                }
            }
    }

    private fun openAppDetails() =
        tryStart(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))

    private fun tryStart(intent: Intent): Boolean = try {
        startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        true
    } catch (e: Exception) {
        false
    }
}
```

- [ ] **Step 2: Verify and commit**

Run: `flutter build apk --debug` → builds.

```powershell
git add android
git commit -m "feat(android): device channel for Xiaomi autostart and battery settings" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 8: Shared UI — theme, bottle, loader, scope, dialogs, test harness

**Files:** create `lib/ui/theme.dart`, `lib/ui/bottle_gauge.dart`, `lib/ui/loader.dart`, `lib/ui/dialogs.dart`, `lib/app/app_scope.dart`, `test/support/fake_platform.dart`, `test/support/app_harness.dart`; test `test/ui/bottle_gauge_test.dart`

- [ ] **Step 1: Write the failing test**

`test/ui/bottle_gauge_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/ui/bottle_gauge.dart';
import 'package:refill/ui/theme.dart';

void main() {
  test('lineY maps full to the top of the body and empty to the bottom', () {
    expect(BottleGauge.lineY(1.0, 240), BottleGauge.capHeight);
    expect(BottleGauge.lineY(0.0, 240), 240);
    expect(BottleGauge.lineY(0.5, 240), BottleGauge.capHeight + (240 - BottleGauge.capHeight) / 2);
  });

  testWidgets('renders in light and dark with an accessible label', (tester) async {
    for (final b in Brightness.values) {
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(b),
        home: const Scaffold(body: BottleGauge(level: 0.5, targetLevel: 0.0)),
      ));
      expect(find.bySemanticsLabel('Bottle ½ full'), findsOneWidget);
    }
  });
}
```

Run: `flutter test test/ui` → FAIL (missing files).

- [ ] **Step 2: Implement**

`lib/ui/theme.dart`:

```dart
import 'package:flutter/material.dart';

/// Palette "Fresh" (approved 2026-12-08): white, clean blue water, Inter.
@immutable
class RefillColors extends ThemeExtension<RefillColors> {
  const RefillColors({
    required this.water,
    required this.waterLine,
    required this.ink,
    required this.muted,
    required this.chip,
    required this.onChip,
    required this.divider,
  });

  final Color water;
  final Color waterLine;
  final Color ink;
  final Color muted;
  final Color chip;
  final Color onChip;
  final Color divider;

  static const light = RefillColors(
    water: Color(0xFFB5D4F4),
    waterLine: Color(0xFF378ADD),
    ink: Color(0xFF042C53),
    muted: Color(0xFF888780),
    chip: Color(0xFFE6F1FB),
    onChip: Color(0xFF0C447C),
    divider: Color(0xFFF1EFE8),
  );

  static const dark = RefillColors(
    water: Color(0xFF185FA5),
    waterLine: Color(0xFF85B7EB),
    ink: Color(0xFFE6F1FB),
    muted: Color(0xFF9A988F),
    chip: Color(0xFF0C447C),
    onChip: Color(0xFFE6F1FB),
    divider: Color(0xFF1F2B38),
  );

  @override
  RefillColors copyWith({
    Color? water,
    Color? waterLine,
    Color? ink,
    Color? muted,
    Color? chip,
    Color? onChip,
    Color? divider,
  }) =>
      RefillColors(
        water: water ?? this.water,
        waterLine: waterLine ?? this.waterLine,
        ink: ink ?? this.ink,
        muted: muted ?? this.muted,
        chip: chip ?? this.chip,
        onChip: onChip ?? this.onChip,
        divider: divider ?? this.divider,
      );

  @override
  RefillColors lerp(RefillColors? other, double t) {
    if (other == null) return this;
    return RefillColors(
      water: Color.lerp(water, other.water, t)!,
      waterLine: Color.lerp(waterLine, other.waterLine, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      chip: Color.lerp(chip, other.chip, t)!,
      onChip: Color.lerp(onChip, other.onChip, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
    );
  }
}

extension RefillThemeContext on BuildContext {
  RefillColors get colors => Theme.of(this).extension<RefillColors>()!;
}

ThemeData buildTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final c = light ? RefillColors.light : RefillColors.dark;
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF185FA5), brightness: brightness).copyWith(
    primary: light ? const Color(0xFF185FA5) : const Color(0xFF85B7EB),
    surface: light ? Colors.white : const Color(0xFF0E1621),
    onSurface: c.ink,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: 'Inter',
    dividerColor: c.divider,
    extensions: [c],
  );
}
```

`lib/ui/bottle_gauge.dart`:

```dart
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/labels.dart';
import 'theme.dart';

/// The hero of the Today screen: a bottle filled to [level], with a dashed
/// line at the next checkpoint's [targetLevel].
class BottleGauge extends StatelessWidget {
  const BottleGauge({
    super.key,
    required this.level,
    this.targetLevel,
    this.width = 88,
    this.height = 240,
  });

  final double level;
  final double? targetLevel;
  final double width;
  final double height;

  static const capHeight = 16.0;

  /// Distance from the widget's top to the line for [level], so labels beside
  /// the bottle can line up with it.
  static double lineY(double level, double height) =>
      capHeight + (height - capHeight) * (1 - level.clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Bottle ${levelLabel(level)} full',
        child: CustomPaint(
          size: Size(width, height),
          painter: _BottlePainter(level: level, target: targetLevel, colors: context.colors),
        ),
      );
}

class _BottlePainter extends CustomPainter {
  _BottlePainter({required this.level, required this.target, required this.colors});

  final double level;
  final double? target;
  final RefillColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = colors.waterLine
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final capWidth = size.width * 0.36;
    final cap = RRect.fromRectAndCorners(
      Rect.fromLTWH((size.width - capWidth) / 2, 0, capWidth, BottleGauge.capHeight),
      topLeft: const Radius.circular(4),
      topRight: const Radius.circular(4),
    );
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, BottleGauge.capHeight, size.width, size.height - BottleGauge.capHeight),
      const Radius.circular(18),
    );

    canvas.save();
    canvas.clipRRect(body);
    canvas.drawRect(
      Rect.fromLTRB(0, BottleGauge.lineY(level, size.height), size.width, size.height),
      Paint()..color = colors.water,
    );
    canvas.restore();

    final t = target;
    if (t != null) {
      final y = BottleGauge.lineY(t, size.height);
      final dash = Paint()
        ..color = colors.onChip
        ..strokeWidth = 1.5;
      for (double x = 4; x < size.width - 4; x += 8) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 4, size.width - 4), y), dash);
      }
    }
    canvas.drawRRect(body, stroke);
    canvas.drawRRect(cap, stroke);
  }

  @override
  bool shouldRepaint(_BottlePainter old) =>
      old.level != level || old.target != target || old.colors != colors;
}
```

`lib/app/app_scope.dart`:

```dart
import 'package:flutter/widgets.dart';

import '../data/refill_repository.dart';
import '../engine/refill_engine.dart';
import '../notify/platform_services.dart';

class AppServices {
  AppServices({required this.repo, required this.engine, required this.platform});

  final RefillRepository repo;
  final RefillEngine engine;
  final PlatformServices platform;

  /// Bumped after every change; every [Loader] reloads.
  final refresh = ValueNotifier<int>(0);

  /// Set when a day-end notification is tapped; the home shell opens the sheet.
  final dayEndRequests = ValueNotifier<DateTime?>(null);

  void changed() => refresh.value++;
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.services;

  @override
  bool updateShouldNotify(AppScope oldWidget) => oldWidget.services != services;
}
```

`lib/ui/loader.dart`:

```dart
import 'package:flutter/material.dart';

import '../app/app_scope.dart';

/// Loads data from the app services and reloads on every [AppServices.changed],
/// keeping the last result on screen while reloading.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});

  final Future<T> Function(AppServices services) load;
  final Widget Function(BuildContext context, T data) builder;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  AppServices? _services;
  T? _data;
  var _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final services = AppScope.of(context);
    if (!identical(services, _services)) {
      _services?.refresh.removeListener(_reload);
      _services = services..refresh.addListener(_reload);
      _reload();
    }
  }

  Future<void> _reload() async {
    final data = await widget.load(_services!);
    if (!mounted) return;
    setState(() {
      _data = data;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _services?.refresh.removeListener(_reload);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _loaded ? widget.builder(context, _data as T) : const Center(child: CircularProgressIndicator());
}
```

`lib/ui/dialogs.dart`:

```dart
import 'package:flutter/material.dart';

/// Asks for a whole number between [min] and [max]; null if cancelled.
Future<int?> askNumber(
  BuildContext context, {
  required String title,
  required String suffix,
  int? initial,
  int min = 1,
  int max = 5000,
}) {
  final controller = TextEditingController(text: initial?.toString() ?? '');
  String? error;
  return showDialog<int>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (dialog, setState) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(suffixText: suffix, errorText: error),
          onChanged: (_) => setState(() => error = null),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value == null || value < min || value > max) {
                setState(() => error = 'Enter $min–$max');
                return;
              }
              Navigator.pop(dialog, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}

Future<int?> pickMinuteOfDay(BuildContext context, int minuteOfDay) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: minuteOfDay ~/ 60, minute: minuteOfDay % 60),
  );
  return picked == null ? null : picked.hour * 60 + picked.minute;
}
```

`test/support/fake_platform.dart`:

```dart
import 'package:refill/notify/platform_services.dart';

class FakePlatform implements PlatformServices {
  var notifications = false;
  var exact = false;
  var xiaomi = true;
  final calls = <String>[];

  @override
  Future<bool> notificationsAllowed() async => notifications;
  @override
  Future<bool> requestNotifications() async {
    calls.add('requestNotifications');
    return notifications = true;
  }
  @override
  Future<bool> exactAllowed() async => exact;
  @override
  Future<bool> requestExact() async {
    calls.add('requestExact');
    return exact = true;
  }
  @override
  Future<bool> isXiaomi() async => xiaomi;
  @override
  Future<void> openAutostart() async => calls.add('openAutostart');
  @override
  Future<void> openBatterySettings() async => calls.add('openBatterySettings');
  @override
  Future<void> sendTestNotification() async => calls.add('test');
}
```

`test/support/app_harness.dart`:

```dart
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
```

- [ ] **Step 3: Run tests** → `flutter test test/ui` → `All tests passed!`

- [ ] **Step 4: Commit**

```powershell
git add lib/ui lib/app test/ui test/support
git commit -m "feat(ui): Fresh theme, bottle gauge, loader, app scope, test harness" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 9: Onboarding

**Files:** create `lib/features/onboarding/onboarding_screen.dart`; test `test/features/onboarding_test.dart`

- [ ] **Step 1: Write the failing widget test**

`test/features/onboarding_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/app_scope.dart';
import 'package:refill/features/onboarding/onboarding_screen.dart';
import 'package:refill/ui/theme.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('four steps save settings, ask permissions and schedule', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    var done = false;
    await tester.pumpWidget(AppScope(
      services: h.services,
      child: MaterialApp(theme: buildTheme(Brightness.light), home: OnboardingScreen(onDone: () => done = true)),
    ));

    expect(find.text('How big is your bottle?'), findsOneWidget);
    await tester.tap(find.text('1000 ml'));
    await tester.tap(find.text('Next'));
    await tester.pump();

    expect(find.text('Daily goal'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('weight')), '70');
    await tester.pump();
    expect(find.text('2300'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pump();

    expect(find.text('Your day'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pump();

    expect(find.text('Allow reminders'), findsOneWidget);
    await tester.tap(find.text('Allow notifications'));
    await settle(tester);
    expect(h.platform.calls, contains('requestNotifications'));
    expect(find.textContaining('Xiaomi'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await settle(tester);
    final s = (await tester.runAsync(h.repo.loadSettings))!;
    expect([s.bottleMl, s.goalMl, s.wakeMinute, s.sleepMinute], [1000, 2300, 420, 1380]);
    expect(h.scheduler.applied, isNotEmpty);
    expect(done, isTrue);
  });
}
```

Run: `flutter test test/features` → FAIL (missing screen).

- [ ] **Step 2: Implement** `lib/features/onboarding/onboarding_screen.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/labels.dart';
import '../../core/models.dart';
import '../../ui/dialogs.dart';
import '../../ui/theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  var _step = 0;
  var _bottleMl = 750;
  var _goalMl = 2000;
  var _wake = 420;
  var _sleep = 1380;
  final _goal = TextEditingController(text: '2000');
  final _custom = TextEditingController();
  final _status = <String, bool>{};
  late final Future<bool> _xiaomi = AppScope.of(context).platform.isXiaomi();

  Future<void> _finish() async {
    final s = AppScope.of(context);
    await s.repo.saveSettings(RefillSettings(
      bottleMl: _bottleMl,
      goalMl: _goalMl,
      wakeMinute: _wake,
      sleepMinute: _sleep,
    ));
    await s.engine.replan();
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final steps = [_bottleStep, _goalStep, _dayStep, _permissionStep];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            LinearProgressIndicator(value: (_step + 1) / steps.length),
            const SizedBox(height: 32),
            Expanded(child: SingleChildScrollView(child: steps[_step](context))),
            Row(children: [
              if (_step > 0) TextButton(onPressed: () => setState(() => _step--), child: const Text('Back')),
              const Spacer(),
              FilledButton(
                onPressed: _step < steps.length - 1 ? () => setState(() => _step++) : _finish,
                child: Text(_step < steps.length - 1 ? 'Next' : 'Start'),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _title(BuildContext context, String title, String subtitle) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(subtitle, style: TextStyle(color: context.colors.muted)),
          const SizedBox(height: 24),
        ],
      );

  Widget _bottleStep(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title(context, 'How big is your bottle?', 'Refill counts your water one bottle at a time.'),
        Wrap(spacing: 8, children: [
          for (final ml in const [500, 750, 1000])
            ChoiceChip(
              label: Text('$ml ml'),
              selected: _bottleMl == ml && _custom.text.isEmpty,
              onSelected: (_) => setState(() {
                _custom.clear();
                _bottleMl = ml;
              }),
            ),
        ]),
        const SizedBox(height: 16),
        TextField(
          controller: _custom,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Other size', suffixText: 'ml'),
          onChanged: (v) => setState(() {
            final ml = int.tryParse(v);
            if (ml != null && ml >= 100 && ml <= 3000) _bottleMl = ml;
          }),
        ),
      ]);

  Widget _goalStep(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title(context, 'Daily goal', 'A common guide is 30–35 ml per kg of body weight. It is a guide, not medical advice.'),
        TextField(
          key: const Key('weight'),
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Your weight (optional)', suffixText: 'kg'),
          onChanged: (v) {
            final kg = int.tryParse(v);
            if (kg == null || kg < 30 || kg > 250) return;
            setState(() {
              _goalMl = suggestGoalMl(kg);
              _goal.text = '$_goalMl';
            });
          },
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _goal,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Goal', suffixText: 'ml'),
          onChanged: (v) {
            final ml = int.tryParse(v);
            if (ml != null && ml >= 500 && ml <= 6000) _goalMl = ml;
          },
        ),
      ]);

  Widget _dayStep(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _title(context, 'Your day', 'Reminders start 30 minutes after you wake and stop an hour before bed.'),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Wake up'),
          trailing: Text(minuteLabel(_wake)),
          onTap: () async {
            final m = await pickMinuteOfDay(context, _wake);
            if (m != null) setState(() => _wake = m);
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Bedtime'),
          trailing: Text(minuteLabel(_sleep)),
          onTap: () async {
            final m = await pickMinuteOfDay(context, _sleep);
            if (m != null) setState(() => _sleep = m);
          },
        ),
      ]);

  Widget _permissionStep(BuildContext context) {
    final platform = AppScope.of(context).platform;
    Future<void> run(String key, Future<bool> Function() f) async {
      final ok = await f();
      if (mounted) setState(() => _status[key] = ok);
    }

    Widget button(String key, String label, Future<bool> Function() f) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: OutlinedButton.icon(
            onPressed: () => run(key, f),
            icon: Icon(_status[key] == true ? Icons.check : Icons.notifications_outlined),
            label: Text(label),
          ),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _title(context, 'Allow reminders', 'Refill only works if your phone lets it remind you on time.'),
      button('notifications', 'Allow notifications', platform.requestNotifications),
      button('exact', 'Allow exact timing', platform.requestExact),
      FutureBuilder<bool>(
        future: _xiaomi,
        builder: (context, snap) => snap.data != true
            ? const SizedBox.shrink()
            : Card(
                margin: const EdgeInsets.only(top: 16),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Text('Xiaomi phones stop reminders unless you allow these two settings.'),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: platform.openAutostart, child: const Text('Turn on autostart')),
                    OutlinedButton(onPressed: platform.openBatterySettings, child: const Text('No battery restrictions')),
                    TextButton(onPressed: platform.sendTestNotification, child: const Text('Send test notification')),
                  ]),
                ),
              ),
      ),
    ]);
  }
}
```

- [ ] **Step 3: Run the test** → `flutter test test/features/onboarding_test.dart` → `All tests passed!`

If it hangs or times out, the cause is drift futures under fake async: wrap the failing interaction in `settle(tester)`. Budget: 15 minutes, then fix the test, never production code (Erik's widget-test rule).

- [ ] **Step 4: Commit**

```powershell
git add lib/features/onboarding test/features/onboarding_test.dart
git commit -m "feat(ui): onboarding with goal suggestion and Xiaomi reliability card" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 10: Today screen, timeline, day-end sheet

**Files:** create `lib/features/today/timeline.dart`, `lib/features/today/day_end_sheet.dart`, `lib/features/today/today_screen.dart`; tests `test/features/timeline_test.dart`, `test/features/today_test.dart`

- [ ] **Step 1: Write failing tests**

`test/features/timeline_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/core/planner.dart';
import 'package:refill/engine/refill_engine.dart';
import 'package:refill/features/today/timeline.dart';

void main() {
  DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);
  const sup = SupplementSpec(id: 3, name: 'Vitamin D', dose: '1000 IU', minuteOfDay: 540, weekdays: {2});

  test('merges checkpoints and supplements in time order with states', () {
    final snap = TodaySnapshot(
      settings: const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380),
      logicalDay: DateTime(2026, 12, 8),
      now: t(8, 0),
      consumedMl: 0,
      bottleLevel: 1.0,
      plan: Plan(
        logicalDay: DateTime(2026, 12, 8),
        checkpoints: [
          Checkpoint(at: t(10, 13), targetTotalMl: 375, targetLevel: 0.5),
          Checkpoint(at: t(12, 56), targetTotalMl: 750, targetLevel: 0.0),
        ],
        supplements: const [],
        dayEndCheckAt: null,
        projectedTotalMl: 2000,
        goalReached: false,
      ),
      supplements: [
        TodaySupplement(spec: sup, at: t(9, 0), done: false),
        TodaySupplement(spec: sup, at: t(7, 30), done: true),
      ],
    );
    final items = buildTimeline(snap);
    expect(items.map((i) => i.label), ['Vitamin D · 1000 IU', 'Vitamin D · 1000 IU', 'Drink down to ½', 'Finish your bottle']);
    expect(items.map((i) => i.state), [TimelineState.done, TimelineState.upcoming, TimelineState.next, TimelineState.upcoming]);
    expect(items[0].supplementId, isNull);
    expect(items[1].supplementId, 3);
  });
}
```

`test/features/today_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/app_scope.dart';
import 'package:refill/core/day_window.dart';
import 'package:refill/core/models.dart';
import 'package:refill/features/today/today_screen.dart';
import 'package:refill/ui/theme.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('quick-add and bottle answers write through the engine', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(() => h.repo.saveSettings(
        const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 0, sleepMinute: 1439)));
    await tester.pumpWidget(AppScope(
      services: h.services,
      child: MaterialApp(theme: buildTheme(Brightness.light), home: const Scaffold(body: TodayScreen())),
    ));
    await settle(tester);
    expect(find.textContaining('of 2000 ml', findRichText: true), findsOneWidget);
    expect(find.text('Notifications are off'), findsOneWidget); // FakePlatform starts denied

    await tester.tap(find.text('+ Glass 250'));
    await settle(tester);
    await tester.tap(find.text('At ½'));
    await settle(tester);

    final day = logicalDayFor(DateTime.now(), 0);
    expect(await tester.runAsync(() => h.repo.consumedMl(day)), 625);
    expect(find.textContaining('625', findRichText: true), findsOneWidget);
  });
}
```

Run: `flutter test test/features` → FAIL (missing files).

- [ ] **Step 2: Implement**

`lib/features/today/timeline.dart`:

```dart
import '../../core/labels.dart';
import '../../engine/refill_engine.dart';

enum TimelineState { done, next, upcoming }

class TimelineItem {
  const TimelineItem({required this.at, required this.label, required this.state, this.supplementId});

  final DateTime at;
  final String label;
  final TimelineState state;

  /// Set for a supplement that can still be marked taken.
  final int? supplementId;
}

List<TimelineItem> buildTimeline(TodaySnapshot snap) => [
      for (var i = 0; i < snap.plan.checkpoints.length; i++)
        TimelineItem(
          at: snap.plan.checkpoints[i].at,
          label: checkpointTitle(snap.plan.checkpoints[i]),
          state: i == 0 ? TimelineState.next : TimelineState.upcoming,
        ),
      for (final sup in snap.supplements)
        TimelineItem(
          at: sup.at,
          label: '${sup.spec.name} · ${sup.spec.dose}',
          state: sup.done ? TimelineState.done : TimelineState.upcoming,
          supplementId: sup.done ? null : sup.spec.id,
        ),
    ]..sort((a, b) => a.at.compareTo(b.at));
```

`lib/features/today/day_end_sheet.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../ui/theme.dart';

const dayEndLevels = <(String, double)>[('Empty', 0), ('¼', 0.25), ('½', 0.5), ('¾', 0.75), ('Full', 1)];

/// "How full is your bottle?" Logs what was drunk since the last answer.
Future<void> showDayEndSheet(BuildContext context, DateTime logicalDay) {
  final services = AppScope.of(context);
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('How full is your bottle now?', style: Theme.of(sheet).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('The bottle you are drinking from right now.', style: TextStyle(color: sheet.colors.muted)),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final (label, level) in dayEndLevels)
              ActionChip(
                label: Text(label),
                onPressed: () async {
                  Navigator.pop(sheet);
                  await services.engine.dayEndLevel(level, logicalDay: logicalDay);
                  services.changed();
                },
              ),
          ]),
        ]),
      ),
    ),
  );
}
```

`lib/features/today/today_screen.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/bottle.dart';
import '../../core/labels.dart';
import '../../core/models.dart';
import '../../engine/refill_engine.dart';
import '../../ui/bottle_gauge.dart';
import '../../ui/dialogs.dart';
import '../../ui/loader.dart';
import '../../ui/theme.dart';
import 'day_end_sheet.dart';
import 'timeline.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) => Loader<TodaySnapshot?>(
        load: (s) => s.engine.snapshot(),
        builder: (context, snap) => snap == null ? const SizedBox.shrink() : _TodayView(snap: snap),
      );
}

class _TodayView extends StatelessWidget {
  const _TodayView({required this.snap});

  final TodaySnapshot snap;
  static const _bottleHeight = 240.0;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final c = context.colors;
    final next = snap.plan.checkpoints.isEmpty ? null : snap.plan.checkpoints.first;

    Future<void> act(Future<Object?> Function() write) async {
      await write();
      services.changed();
    }

    Widget chip(String label, VoidCallback onTap) => ActionChip(
          label: Text(label, style: TextStyle(color: c.onChip)),
          backgroundColor: c.chip,
          side: BorderSide.none,
          onPressed: onTap,
        );

    return ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 24), children: [
      // Spec §8: notifications denied → banner; manual tracking still works.
      FutureBuilder<bool>(
        future: services.platform.notificationsAllowed(),
        builder: (context, allowed) => allowed.data != false
            ? const SizedBox.shrink()
            : Card(
                color: c.chip,
                margin: const EdgeInsets.only(bottom: 16),
                child: ListTile(
                  title: Text('Notifications are off', style: TextStyle(color: c.onChip)),
                  subtitle: Text('Refill cannot remind you. Tracking still works.', style: TextStyle(color: c.onChip)),
                  trailing: TextButton(
                    onPressed: () => services.platform.requestNotifications().then((_) => services.changed()),
                    child: const Text('Allow'),
                  ),
                ),
              ),
      ),
      Text(weekdayName(snap.logicalDay), style: TextStyle(color: c.muted, fontSize: 13)),
      Text.rich(TextSpan(children: [
        TextSpan(
          text: '${snap.consumedMl}',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: c.ink, fontWeight: FontWeight.w500),
        ),
        TextSpan(text: '  of ${snap.settings.goalMl} ml', style: TextStyle(color: c.muted)),
      ])),
      Text(paceText(snap.plan, snap.settings.goalMl), style: TextStyle(color: c.muted, fontSize: 13)),
      const SizedBox(height: 20),
      SizedBox(
        height: _bottleHeight,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(width: 12),
          BottleGauge(level: snap.bottleLevel, targetLevel: next?.targetLevel, height: _bottleHeight),
          const SizedBox(width: 16),
          Expanded(
            child: Stack(children: [
              if (next != null)
                Positioned(
                  top: BottleGauge.lineY(next.targetLevel, _bottleHeight) - 10,
                  left: 0,
                  right: 0,
                  child: Text('${hhmm(next.at)} · ${checkpointTitle(next).toLowerCase()}',
                      style: TextStyle(color: c.onChip, fontWeight: FontWeight.w500)),
                )
              else
                Text(snap.plan.goalReached ? 'Goal reached' : 'No more reminders today',
                    style: TextStyle(color: c.muted)),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 20),
      Wrap(spacing: 8, runSpacing: 8, children: [
        chip('Emptied & refilled', () => act(() => services.engine.answerBottle(BottleAnswer.empty))),
        chip('At ½', () => act(() => services.engine.answerBottle(BottleAnswer.half))),
        chip('+ Glass 250', () => act(() => services.engine.quickAdd(250))),
        chip('+ Coffee 200', () => act(() => services.engine.quickAdd(200))),
        chip('+ Custom', () async {
          final ml = await askNumber(context, title: 'Add water', suffix: 'ml', max: 3000);
          if (ml != null) await act(() => services.engine.quickAdd(ml));
        }),
        chip('Log level', () => showDayEndSheet(context, snap.logicalDay)),
      ]),
      const SizedBox(height: 24),
      for (final item in buildTimeline(snap))
        _TimelineRow(
          item: item,
          onTaken: item.supplementId == null
              ? null
              : () => act(() => services.engine.markSupplement(item.supplementId!, SupplementStatus.taken)),
        ),
    ]);
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.item, this.onTaken});

  final TimelineItem item;
  final VoidCallback? onTaken;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isNext = item.state == TimelineState.next;
    final color = switch (item.state) {
      TimelineState.done => c.muted,
      TimelineState.next => c.ink,
      TimelineState.upcoming => c.ink.withValues(alpha: 0.75),
    };
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.divider))),
      child: Row(children: [
        SizedBox(width: 56, child: Text(hhmm(item.at), style: TextStyle(color: color))),
        Expanded(
          child: Text(item.label,
              style: TextStyle(color: color, fontWeight: isNext ? FontWeight.w500 : FontWeight.w400)),
        ),
        if (item.state == TimelineState.done) Icon(Icons.check, size: 18, color: c.muted),
        if (isNext) Text('next', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
        if (onTaken != null) TextButton(onPressed: onTaken, child: const Text('Taken')),
      ]),
    );
  }
}
```

- [ ] **Step 3: Run tests** → `flutter test test/features` → `All tests passed!` (same 15-minute widget-test budget as Task 9).

- [ ] **Step 4: Commit**

```powershell
git add lib/features/today test/features
git commit -m "feat(ui): Today screen with marked bottle, quick-add, timeline, day-end sheet" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 11: Supplements screen

**Files:** create `lib/features/supplements/supplements_screen.dart`; test `test/features/supplements_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/app_scope.dart';
import 'package:refill/core/models.dart';
import 'package:refill/features/supplements/supplements_screen.dart';
import 'package:refill/ui/theme.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('add a supplement, then remove it', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(() => h.repo.saveSettings(
        const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380)));
    await tester.pumpWidget(AppScope(
      services: h.services,
      child: MaterialApp(theme: buildTheme(Brightness.light), home: const SupplementsScreen()),
    ));
    await settle(tester);
    expect(find.text('Add the pills or supplements you take.'), findsOneWidget);

    await tester.tap(find.byTooltip('Add supplement'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Enter a name'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('name')), 'Vitamin D');
    await tester.enterText(find.byKey(const Key('dose')), '1000 IU');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Vitamin D'), findsOneWidget);
    expect((await tester.runAsync(h.repo.activeSupplements))!.single.name, 'Vitamin D');
    expect(h.scheduler.applied, isNotEmpty);

    await tester.tap(find.text('Vitamin D'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await settle(tester);
    expect(await tester.runAsync(h.repo.activeSupplements), isEmpty);
  });
}
```

Run → FAIL.

- [ ] **Step 2: Implement** `lib/features/supplements/supplements_screen.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/labels.dart';
import '../../core/models.dart';
import '../../ui/dialogs.dart';
import '../../ui/loader.dart';
import '../../ui/theme.dart';

class SupplementsScreen extends StatelessWidget {
  const SupplementsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        floatingActionButton: FloatingActionButton(
          tooltip: 'Add supplement',
          onPressed: () => editSupplement(context, null),
          child: const Icon(Icons.add),
        ),
        body: Loader<List<SupplementSpec>>(
          load: (s) => s.repo.activeSupplements(),
          builder: (context, list) => list.isEmpty
              ? Center(
                  child: Text('Add the pills or supplements you take.', style: TextStyle(color: context.colors.muted)))
              : ListView(children: [
                  for (final sup in list)
                    ListTile(
                      title: Text(sup.name),
                      subtitle: Text('${sup.dose} · ${minuteLabel(sup.minuteOfDay)} · ${weekdaysLabel(sup.weekdays)}'),
                      onTap: () => editSupplement(context, sup),
                    ),
                ]),
        ),
      );
}

const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

Future<void> editSupplement(BuildContext context, SupplementSpec? existing) {
  final services = AppScope.of(context);
  final name = TextEditingController(text: existing?.name ?? '');
  final dose = TextEditingController(text: existing?.dose ?? '');
  var minute = existing?.minuteOfDay ?? 540;
  final days = {...?existing?.weekdays ?? const {1, 2, 3, 4, 5, 6, 7}};
  String? error;

  Future<void> done(BuildContext sheet) async {
    Navigator.pop(sheet);
    await services.engine.replan();
    services.changed();
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setState) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.of(sheet).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
            key: const Key('name'),
            controller: name,
            decoration: InputDecoration(labelText: 'Name', hintText: 'Vitamin D', errorText: error),
            onChanged: (_) => setState(() => error = null),
          ),
          TextField(
            key: const Key('dose'),
            controller: dose,
            decoration: const InputDecoration(labelText: 'Dose', hintText: '1000 IU'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Time'),
            trailing: Text(minuteLabel(minute)),
            onTap: () async {
              final m = await pickMinuteOfDay(sheet, minute);
              if (m != null) setState(() => minute = m);
            },
          ),
          Wrap(spacing: 4, children: [
            for (var d = 1; d <= 7; d++)
              FilterChip(
                label: Text(_dayLetters[d - 1]),
                selected: days.contains(d),
                onSelected: (on) => setState(() => on ? days.add(d) : days.remove(d)),
              ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            if (existing != null)
              TextButton(
                onPressed: () async {
                  await services.repo.setSupplementActive(existing.id, active: false);
                  if (sheet.mounted) await done(sheet);
                },
                child: const Text('Remove'),
              ),
            const Spacer(),
            FilledButton(
              onPressed: () async {
                if (name.text.trim().isEmpty) {
                  setState(() => error = 'Enter a name');
                  return;
                }
                final weekdays = days.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : days;
                if (existing == null) {
                  await services.repo.addSupplement(
                      name: name.text.trim(), dose: dose.text.trim(), minuteOfDay: minute, weekdays: weekdays);
                } else {
                  await services.repo.updateSupplement(
                      id: existing.id, name: name.text.trim(), dose: dose.text.trim(), minuteOfDay: minute, weekdays: weekdays);
                }
                if (sheet.mounted) await done(sheet);
              },
              child: const Text('Save'),
            ),
          ]),
        ]),
      ),
    ),
  );
}
```

- [ ] **Step 3: Run test** → passes. **Step 4: Commit**

```powershell
git add lib/features/supplements test/features/supplements_test.dart
git commit -m "feat(ui): supplements list and edit sheet" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 12: History screen

**Files:** create `lib/features/history/history_screen.dart`; test `test/features/history_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/app_scope.dart';
import 'package:refill/core/day_window.dart';
import 'package:refill/core/models.dart';
import 'package:refill/features/history/history_screen.dart';
import 'package:refill/ui/theme.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('shows streak and average and switches range', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    final today = logicalDayFor(DateTime.now(), 0);
    await tester.runAsync(() async {
      await h.repo.saveSettings(const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 0, sleepMinute: 1439));
      for (var i = 0; i < 3; i++) {
        final d = DateTime(today.year, today.month, today.day - i);
        await h.repo.addIntake(logicalDay: d, at: d, ml: 2100, source: IntakeSource.quick);
      }
    });
    await tester.pumpWidget(AppScope(
      services: h.services,
      child: MaterialApp(theme: buildTheme(Brightness.light), home: const Scaffold(body: HistoryScreen())),
    ));
    await settle(tester);
    expect(find.text('3 day streak'), findsOneWidget);
    expect(find.text('Average 900 ml'), findsOneWidget); // 6300 / 7

    await tester.tap(find.text('30 days'));
    await settle(tester);
    expect(find.text('Average 210 ml'), findsOneWidget); // 6300 / 30
  });
}
```

Run → FAIL.

- [ ] **Step 2: Implement** `lib/features/history/history_screen.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/day_window.dart';
import '../../core/history.dart';
import '../../ui/loader.dart';
import '../../ui/theme.dart';

class HistoryData {
  const HistoryData({required this.days, required this.goalMl, required this.streak});

  final List<(DateTime, int)> days;
  final int goalMl;
  final int streak;

  int get average => days.isEmpty ? 0 : (days.fold<int>(0, (sum, d) => sum + d.$2) / days.length).round();
}

Future<HistoryData?> loadHistory(AppServices services, int range) async {
  final s = await services.repo.loadSettings();
  if (s == null) return null;
  final today = logicalDayFor(DateTime.now(), s.wakeMinute);
  DateTime back(int n) => DateTime(today.year, today.month, today.day - n);
  final totals = await services.repo.dailyTotals(back(365), today);
  return HistoryData(
    days: [for (var i = range - 1; i >= 0; i--) (back(i), totals[dayKey(back(i))] ?? 0)],
    goalMl: s.goalMl,
    streak: goalStreak(totals, s.goalMl, today),
  );
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  var _range = 7;

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 7, label: Text('7 days')),
            ButtonSegment(value: 30, label: Text('30 days')),
          ],
          selected: {_range},
          onSelectionChanged: (v) => setState(() => _range = v.first),
        ),
        const SizedBox(height: 24),
        Loader<HistoryData?>(
          key: ValueKey(_range),
          load: (s) => loadHistory(s, _range),
          builder: (context, data) => data == null ? const SizedBox.shrink() : _HistoryView(data: data),
        ),
      ]);
}

class _HistoryView extends StatelessWidget {
  const _HistoryView({required this.data});

  final HistoryData data;
  static const _chartHeight = 160.0;
  static const _scale = 1.25; // bars can go 25% over the goal line

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final goalY = _chartHeight / _scale;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${data.streak} day streak', style: Theme.of(context).textTheme.titleLarge?.copyWith(color: c.ink)),
      Text('Average ${data.average} ml', style: TextStyle(color: c.muted)),
      const SizedBox(height: 24),
      SizedBox(
        height: _chartHeight,
        child: Stack(children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: goalY,
            child: Container(height: 1, color: c.waterLine),
          ),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final (_, ml) in data.days)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: data.days.length > 7 ? 1 : 6),
                  child: Container(
                    height: (ml / data.goalMl).clamp(0.0, _scale) / _scale * _chartHeight,
                    decoration: BoxDecoration(
                      color: ml >= data.goalMl ? c.waterLine : c.water,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ),
                ),
              ),
          ]),
        ]),
      ),
      if (data.days.length <= 7) ...[
        const SizedBox(height: 8),
        Row(children: [
          for (final (day, _) in data.days)
            Expanded(
              child: Text(const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1],
                  textAlign: TextAlign.center, style: TextStyle(color: c.muted, fontSize: 12)),
            ),
        ]),
      ],
    ]);
  }
}
```

- [ ] **Step 3: Run test** → passes. **Step 4: Commit**

```powershell
git add lib/features/history test/features/history_test.dart
git commit -m "feat(ui): history bars, average and streak" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 13: Settings screen

**Files:** create `lib/features/settings/settings_screen.dart`; test `test/features/settings_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/app_scope.dart';
import 'package:refill/core/models.dart';
import 'package:refill/features/settings/settings_screen.dart';
import 'package:refill/ui/theme.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('edit goal, toggle reminders, pause today, reliability actions', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(() => h.repo.saveSettings(
        const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380)));
    await tester.pumpWidget(AppScope(
      services: h.services,
      child: MaterialApp(theme: buildTheme(Brightness.light), home: const Scaffold(body: SettingsScreen())),
    ));
    await settle(tester);

    await tester.tap(find.text('Daily goal'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '2500');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect((await tester.runAsync(h.repo.loadSettings))!.goalMl, 2500);
    expect(find.text('2500 ml'), findsOneWidget);

    await tester.tap(find.text('Reminders'));
    await settle(tester);
    expect((await tester.runAsync(h.repo.loadSettings))!.remindersEnabled, isFalse);
    expect(h.scheduler.last, isEmpty);
    await tester.tap(find.text('Reminders'));
    await settle(tester);

    await tester.tap(find.text('Pause for today'));
    await settle(tester);
    expect((await tester.runAsync(h.repo.loadSettings))!.quietUntil, isNotNull);

    await tester.scrollUntilVisible(find.text('Send test notification'), 200);
    await tester.tap(find.text('Send test notification'));
    await tester.tap(find.text('Turn on autostart'));
    await settle(tester);
    expect(h.platform.calls, containsAll(['test', 'openAutostart']));
  });
}
```

Run → FAIL.

- [ ] **Step 2: Implement** `lib/features/settings/settings_screen.dart`:

```dart
import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/day_window.dart';
import '../../core/labels.dart';
import '../../core/models.dart';
import '../../ui/dialogs.dart';
import '../../ui/loader.dart';
import '../../ui/theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Loader<RefillSettings?>(
        load: (s) => s.repo.loadSettings(),
        builder: (context, s) => s == null ? const SizedBox.shrink() : _SettingsView(settings: s),
      );
}

class _SettingsView extends StatelessWidget {
  const _SettingsView({required this.settings});

  final RefillSettings settings;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final s = settings;

    Future<void> save(RefillSettings next) async {
      await services.repo.saveSettings(next);
      await services.engine.replan();
      services.changed();
    }

    Widget header(String text) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
          child: Text(text, style: TextStyle(color: context.colors.muted, fontSize: 13)),
        );

    final now = DateTime.now();
    final paused = s.quietUntil != null && now.isBefore(s.quietUntil!);

    return ListView(children: [
      header('Water'),
      ListTile(
        title: const Text('Bottle size'),
        trailing: Text('${s.bottleMl} ml'),
        onTap: () async {
          final v = await askNumber(context, title: 'Bottle size', suffix: 'ml', initial: s.bottleMl, min: 100, max: 3000);
          if (v != null) await save(s.copyWith(bottleMl: v));
        },
      ),
      ListTile(
        title: const Text('Daily goal'),
        trailing: Text('${s.goalMl} ml'),
        onTap: () async {
          final v = await askNumber(context, title: 'Daily goal', suffix: 'ml', initial: s.goalMl, min: 500, max: 6000);
          if (v != null) await save(s.copyWith(goalMl: v));
        },
      ),
      ListTile(
        title: const Text('Wake up'),
        trailing: Text(minuteLabel(s.wakeMinute)),
        onTap: () async {
          final m = await pickMinuteOfDay(context, s.wakeMinute);
          if (m != null) await save(s.copyWith(wakeMinute: m));
        },
      ),
      ListTile(
        title: const Text('Bedtime'),
        trailing: Text(minuteLabel(s.sleepMinute)),
        onTap: () async {
          final m = await pickMinuteOfDay(context, s.sleepMinute);
          if (m != null) await save(s.copyWith(sleepMinute: m));
        },
      ),
      header('Schedule'),
      SwitchListTile(
        title: const Text('Reminders'),
        value: s.remindersEnabled,
        onChanged: (on) => save(s.copyWith(remindersEnabled: on)),
      ),
      ListTile(
        title: const Text('Later snoozes for'),
        trailing: SegmentedButton<int>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 15, label: Text('15')),
            ButtonSegment(value: 30, label: Text('30')),
            ButtonSegment(value: 60, label: Text('60')),
          ],
          selected: {s.snoozeMinutes},
          onSelectionChanged: (v) => save(s.copyWith(snoozeMinutes: v.first)),
        ),
      ),
      ListTile(
        title: Text(paused ? 'Paused until ${hhmm(s.quietUntil!)} tomorrow' : 'Pause for today'),
        trailing: paused ? const Text('Resume') : null,
        onTap: () {
          if (paused) {
            save(s.copyWith(clearQuiet: true));
            return;
          }
          final today = logicalDayFor(now, s.wakeMinute);
          final tomorrow = DateTime(today.year, today.month, today.day + 1);
          save(s.copyWith(
            quietUntil: DayWindow(logicalDay: tomorrow, wakeMinute: s.wakeMinute, sleepMinute: s.sleepMinute)
                .reminderStart,
          ));
        },
      ),
      header('Reliability'),
      const _ReliabilityTiles(),
    ]);
  }
}

class _ReliabilityTiles extends StatefulWidget {
  const _ReliabilityTiles();

  @override
  State<_ReliabilityTiles> createState() => _ReliabilityTilesState();
}

class _ReliabilityTilesState extends State<_ReliabilityTiles> {
  late Future<(bool, bool, bool)> _status;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _status = _load();
  }

  Future<(bool, bool, bool)> _load() async {
    final p = AppScope.of(context).platform;
    return (await p.notificationsAllowed(), await p.exactAllowed(), await p.isXiaomi());
  }

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).platform;
    void refresh() => setState(() => _status = _load());
    return FutureBuilder<(bool, bool, bool)>(
      future: _status,
      builder: (context, snap) {
        final (notifications, exact, xiaomi) = snap.data ?? (true, true, false);
        return Column(children: [
          ListTile(
            title: const Text('Notifications'),
            subtitle: Text(notifications ? 'Allowed' : 'Off: Refill cannot remind you'),
            trailing: notifications ? null : const Text('Allow'),
            onTap: notifications ? null : () => p.requestNotifications().then((_) => refresh()),
          ),
          ListTile(
            title: const Text('Exact timing'),
            subtitle: Text(exact ? 'Allowed' : 'Off: reminders may be a few minutes late'),
            trailing: exact ? null : const Text('Allow'),
            onTap: exact ? null : () => p.requestExact().then((_) => refresh()),
          ),
          if (xiaomi) ...[
            ListTile(title: const Text('Turn on autostart'), onTap: p.openAutostart),
            ListTile(title: const Text('No battery restrictions'), onTap: p.openBatterySettings),
          ],
          ListTile(title: const Text('Send test notification'), onTap: p.sendTestNotification),
        ]);
      },
    );
  }
}
```

- [ ] **Step 3: Run test** → passes. **Step 4: Commit**

```powershell
git add lib/features/settings test/features/settings_test.dart
git commit -m "feat(ui): settings with pause, snooze length and reliability checks" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 14: App shell and main wiring

**Files:** create `lib/app/refill_app.dart`; rewrite `lib/main.dart`; test `test/app/refill_app_test.dart`

- [ ] **Step 1: Write the failing test**

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/app/refill_app.dart';
import 'package:refill/core/models.dart';

import '../support/app_harness.dart';

void main() {
  testWidgets('no settings shows onboarding', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.pumpWidget(RefillApp(services: h.services));
    await settle(tester);
    expect(find.text('How big is your bottle?'), findsOneWidget);
  });

  testWidgets('with settings shows the four tabs and a day-end request opens the sheet', (tester) async {
    final h = AppHarness();
    addTearDown(h.dispose);
    await tester.runAsync(() => h.repo.saveSettings(
        const RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380)));
    await tester.pumpWidget(RefillApp(services: h.services));
    await settle(tester);
    for (final tab in ['Today', 'Supplements', 'History', 'Settings']) {
      expect(find.text(tab), findsWidgets);
    }
    h.services.dayEndRequests.value = DateTime(2026, 12, 8);
    await tester.pumpAndSettle();
    expect(find.text('How full is your bottle now?'), findsOneWidget);
  });
}
```

Run → FAIL.

- [ ] **Step 2: Implement** `lib/app/refill_app.dart`:

```dart
import 'dart:async';

import 'package:flutter/material.dart';

import '../core/models.dart';
import '../features/history/history_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/supplements/supplements_screen.dart';
import '../features/today/day_end_sheet.dart';
import '../features/today/today_screen.dart';
import '../ui/loader.dart';
import '../ui/theme.dart';
import 'app_scope.dart';

class RefillApp extends StatelessWidget {
  const RefillApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) => AppScope(
        services: services,
        child: MaterialApp(
          title: 'Refill',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: ThemeMode.system,
          home: Loader<RefillSettings?>(
            load: (s) => s.repo.loadSettings(),
            builder: (context, settings) =>
                settings == null ? OnboardingScreen(onDone: services.changed) : const HomeShell(),
          ),
        ),
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  var _tab = 0;
  AppServices? _services;
  late final AppLifecycleListener _lifecycle;

  /// Keeps "next" current and picks up answers written by notification buttons.
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => _services?.changed());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final services = AppScope.of(context);
    if (!identical(services, _services)) {
      _services?.dayEndRequests.removeListener(_onDayEnd);
      _services = services..dayEndRequests.addListener(_onDayEnd);
      WidgetsBinding.instance.addPostFrameCallback((_) => _onDayEnd());
    }
  }

  Future<void> _onResume() async {
    await _services!.engine.replan();
    _services!.changed();
  }

  void _onDayEnd() {
    final day = _services!.dayEndRequests.value;
    if (day == null || !mounted) return;
    _services!.dayEndRequests.value = null;
    showDayEndSheet(context, day);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _tick.cancel();
    _services?.dayEndRequests.removeListener(_onDayEnd);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: IndexedStack(index: _tab, children: const [
            TodayScreen(),
            SupplementsScreen(),
            HistoryScreen(),
            SettingsScreen(),
          ]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.water_drop_outlined), label: 'Today'),
            NavigationDestination(icon: Icon(Icons.medication_outlined), label: 'Supplements'),
            NavigationDestination(icon: Icon(Icons.bar_chart_outlined), label: 'History'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
          ],
        ),
      );
}
```

The test's periodic timer: if `flutter test` reports "A Timer is still pending", dispose happens at teardown; add `await tester.pumpWidget(const SizedBox())` at the end of the second test to unmount.

`lib/main.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'app/app_scope.dart';
import 'app/refill_app.dart';
import 'core/day_window.dart';
import 'core/models.dart';
import 'data/database.dart';
import 'data/database_file.dart';
import 'data/refill_repository.dart';
import 'engine/action_runner.dart';
import 'engine/refill_engine.dart';
import 'notify/local_reminder_scheduler.dart';
import 'notify/platform_services.dart';
import 'notify/reminder_specs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dbPath = await defaultDbPath();
  final repo = RefillRepository(RefillDatabase(openRefillFile(dbPath)));
  final plugin = FlutterLocalNotificationsPlugin();
  final scheduler = LocalReminderScheduler(plugin, dbPath: dbPath);
  final services = AppServices(
    repo: repo,
    engine: RefillEngine(repo: repo, scheduler: scheduler),
    platform: DevicePlatformServices(plugin),
  );
  await LocalReminderScheduler.initialize(plugin, onResponse: (r) => _onResponse(r, services, scheduler));
  runApp(RefillApp(services: services));

  final launch = await plugin.getNotificationAppLaunchDetails();
  final response = launch?.notificationResponse;
  if ((launch?.didNotificationLaunchApp ?? false) && response != null) {
    await _onResponse(response, services, scheduler);
  }
  // App start covers reboot, timezone change and day rollover.
  await services.engine.replan();
  services.changed();
}

Future<void> _onResponse(
  NotificationResponse response,
  AppServices services,
  LocalReminderScheduler scheduler,
) async {
  final payload = ReminderPayload.tryDecode(response.payload);
  if (payload == null) return;
  final action = ReminderAction.fromId(response.actionId);
  if (action == null) {
    if (payload.kind == NotificationKind.dayEnd) services.dayEndRequests.value = dayFromKey(payload.dayKey);
    return;
  }
  if (action == ReminderAction.later) {
    await scheduler.snooze(response.id, payload);
    return;
  }
  await runActionWithRetry(services.engine, payload, action);
  services.changed();
}
```

- [ ] **Step 3: Verify**

Run: `flutter analyze` → `No issues found!`; `flutter test` → `All tests passed!`; `flutter build apk --release` → builds.

- [ ] **Step 4: Commit**

```powershell
git add lib test
git commit -m "feat(app): home shell, notification launch handling, main wiring" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 15: Device check on the Xiaomi (gate)

Real notification behaviour is only proven on the phone. Erik runs this; I install and read logs.

- [ ] **Step 1: Install**

With the phone on USB (debugging on): `flutter build apk --release` then `adb install -r build\app\outputs\flutter-apk\app-release.apk`. If no device is connected, send Erik the APK path.

- [ ] **Step 2: Erik's checklist** (set wake/bed so the window covers the test, and a 500 ml bottle for quick checkpoints)

1. Onboarding: notifications and exact timing granted; Xiaomi card shows; autostart and battery buttons open the right MIUI screens; test notification arrives.
2. A checkpoint fires within a minute of its time (exact) with three buttons.
3. App swiped away from recents → press `At ½` → reopen: total +250, bottle at ½, next checkpoint moved.
4. `Emptied & refilled` with the app closed → logged once (press it on the nudge too: still once).
5. `Later` → the same reminder returns after the snooze length.
6. Ignore a checkpoint → exactly one nudge 20 min later, then nothing.
7. Supplement merged with a checkpoint shows `Taken`; standalone shows `Taken / Skip`.
8. Day-end notification → tap → sheet opens on that day.
9. Reboot the phone → next reminder still fires.
10. Battery saver on → reminders still fire.
11. Reaching the goal → one "Goal reached" notification, no more water reminders today.
12. Dark mode on → screens readable, bottle visible.

- [ ] **Step 3: If buttons do nothing with the app closed**

Read `adb logcat -d | findstr /i "flutter refill"`. Known fallback (PersonalOS D-073 pattern): mark water/pill actions `showsUserInterface: true` in `LocalReminderScheduler.details`, so a tap opens the app and `_onResponse` runs on the main isolate. Make that change only if the background path is proven broken, and record why in the plan's review outcome.

- [ ] **Step 4: Record results** in a new "Device check" section at the end of this plan (date, phone model, each item pass/fail). Commit.

---

### Task 16: Full verification and one independent review

- [ ] `flutter analyze` → `No issues found!`
- [ ] `flutter test` → `All tests passed!`
- [ ] `git grep -n "package:flutter\|package:drift" lib/core` → no output.
- [ ] Dispatch one independent reviewer (code-reviewer agent) on `git diff main...plan-2-notifications-and-screens -- lib test android/app/src`, ignoring `database.g.dart`. Focus: background isolate safety, dedupe/transaction correctness, notification id collisions, timer/listener leaks, dark-mode contrast, spec §5/§7/§8 gaps.
- [ ] Fix confirmed findings with tests; record the outcome in a "Review outcome" section here; commit.

---

### Task 17: README and screenshots

- [ ] **Step 1: Screenshots** from the phone (light and dark Today, onboarding Xiaomi card, a notification with buttons, History):

```powershell
adb exec-out screencap -p > docs/screenshots/today-light.png
```

(one command per screen; files under `docs/screenshots/`).

- [ ] **Step 2: Replace `README.md`** with: one-line pitch; the problem (water apps are tedious or nag until muted); the idea (bottle-based tracking, half-bottle checkpoints, adaptive timing, one nudge); screenshots; how reminders survive Android battery killers (exact alarms, background actions, Xiaomi setup); architecture sketch (`core` pure planner → `engine` single pipeline → `notify` specs → plugin); tests count; build steps (`flutter pub get`, `flutter run`); MIT licence; "Inter font: SIL OFL".

- [ ] **Step 3: Commit, merge, push** (push is pre-approved for existing repos)

```powershell
git add README.md docs/screenshots
git commit -m "docs: portfolio README with screenshots" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

Then ask Erik before merging `plan-2-notifications-and-screens` into `main`; after his yes, fast-forward and push with the Erik-Fazlla token pattern.

---

## Spec coverage

| Spec item | Task |
|---|---|
| §3 actionable notifications, snooze, nudge | 4, 5, 6, 15 |
| §3 quick-add, day-end check | 10 |
| §3 supplements | 11, 4, 5 |
| §3 history 7/30 + streak | 2, 3, 12 |
| §3 settings and self-check | 13 |
| §4 rule 4 background isolate, same pipeline | 5, 6 |
| §5 goal reached once | 5 |
| §7 all five screens | 9–14 |
| §8 reschedule on start/resume/boot, exact fallback, permission denied banner | 1, 6, 10, 13, 14 |
| §8 failed background action | 6 (caught; claim rolls back with the write, so the next open replans and the user can answer again; not logged as "failed": deliberate) |
| §9 widget tests, on-device checklist | 8–15 |
| §10 success criteria | 15, 17 |
| Plan 1 review a–e | 5 (a, b, c, d), 4 + 10 labels (e) |

---

## Review outcome (2026-12-08)

Built inline in one pass (Tasks 1–14); `flutter analyze` clean, 99 tests, release APK builds (55.2 MB). Inter 4.1 (Regular, Medium, SemiBold, SIL OFL) bundled after Erik approved the download. One independent reviewer (flutter-reviewer). Findings:

| # | Finding | Outcome |
|---|---|---|
| 1 | "Later" snooze cancelled by the next replan | Fixed: snoozes use ids ≥ 5000 (`snoozeIdFor`), `apply` keeps them |
| 2 | Notification still in the tray after an in-app answer logs twice | Fixed: `handleAction` ignores bottle taps older than the last bottle answer, and supplements already done today; tests added |
| 3 | "Later" still fires the nudge | Fixed: snooze cancels `nudgeIdFor(id)` |
| 4 | Claim transaction can hit SQLITE_BUSY_SNAPSHOT under WAL | Fixed: 3 attempts with 200/400 ms backoff |
| 5 | Two isolates applying at once can leave stale reminders | Accepted: rare (needs a background tap during an app write); a stale reminder is harmless because of #2, and the next replan corrects it |
| 6 | `_onResponse` could throw; failures not logged | Fixed the throw; not logging failures stays deliberate (spec coverage table) |
| 7 | Reminders stop if the app isn't opened for 2 days | Improved: horizon is today + 2 days (`upcomingDays`); timezone change still corrects on next open |
| 8 | No progress ring on Today | Deliberate: approved design A replaces it with the marked bottle |
| 9 | Dark-mode contrast of bottle and chips; light muted text 3.5:1 | Fixed: dark water #2A78C4, line #B5D4F4, chip #1B4F86 + border; muted #6E6D66 |
| 10 | Controller leaks, Loader race and endless spinner on error | Fixed onboarding dispose, Loader generation guard + error text; dialog controllers left (short-lived) |

Remaining before merge: Task 15 device check on the Xiaomi (Erik), Task 17 README with screenshots.

## Device check (Task 15), in progress

**2026-12-08, Redmi Note 13 Pro+ (23090RA98G), HyperOS / Android 16, release APK 0ea7d86:**
- Installed over USB after turning on Developer options → Install via USB and accepting the on-phone prompt (first attempts failed with `INSTALL_FAILED_USER_RESTRICTED`).
- App starts with no crash in logcat; onboarding renders in dark mode with Inter.
- Erik: the in-app logic works.
- Not tested that night (past bedtime): checklist items 2–11.

**2026-12-09:** Erik reports the notifications work on the phone (checkpoints and their buttons). Task 15 gate passed on his word; per-item results were not itemised.

`adb` is at `D:\SDKs\Android\platform-tools\adb.exe` (not on PATH).
