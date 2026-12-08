# Refill — Plan 1 of 3: Core Engine Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A tested, UI-free engine for Refill: logical day and reminder window, bottle-level model, planner (checkpoints, supplements, day-end check), drift persistence, and the single `log → plan → schedule` pipeline driven by a fake scheduler.

**Architecture:** `lib/core/` is pure Dart (no Flutter, no plugins) and holds all rules from spec §5. `lib/data/` wraps drift. `lib/engine/` wires them: every user event writes to the repository, rebuilds the plan, and hands it to a `ReminderScheduler` interface. Plan 2 implements that interface with real Android notifications; Plan 3 builds the UI after a design preview.

**Tech Stack:** Flutter 3.44 / Dart, drift + drift_flutter (SQLite), drift_dev + build_runner (codegen), flutter_test.

**Spec:** `docs/specs/2026-12-08-refill-design.md`

**Plan series:**
- **Plan 1 (this):** core engine, fully unit-tested, no UI, no real notifications.
- **Plan 2:** `flutter_local_notifications` scheduler, notification buttons + background isolate, nudge/snooze, boot/timezone rescheduling, Xiaomi on-device checklist.
- **Plan 3:** UI (onboarding, Today, Supplements, History, Settings), written after the design preview is approved.

**Conventions:**
- Times of day are stored as **minutes from midnight** (`int`, e.g. 07:00 = 420).
- A **logical day** is a local `DateTime` at 00:00 of the calendar date on which that day's wake time falls.
- All commands run from `D:\Projects\Owned\Refill`.
- Commit identity is already set in the repo (Erik-Fazlla no-reply email). Every commit message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

---

## File structure

| File | Responsibility |
|---|---|
| `lib/core/models.dart` | Value types: `RefillSettings`, `IntakeSource`, `SupplementStatus`, `NotificationKind`, `SupplementSpec`, weekday mask helpers |
| `lib/core/day_window.dart` | `logicalDayFor()`, `DayWindow` (wake/sleep, reminder window, day-end time) |
| `lib/core/bottle.dart` | `BottleAnswer`, `BottleUpdate`, `applyBottleAnswer()`, `applyDayEndLevel()`, `levelAfterDrinking()` |
| `lib/core/planner.dart` | `PlanInput`, `Checkpoint`, `SupplementReminder`, `Plan`, `buildPlan()` |
| `lib/data/database.dart` | drift tables + `RefillDatabase` |
| `lib/data/refill_repository.dart` | All reads/writes the engine needs |
| `lib/engine/reminder_scheduler.dart` | `ReminderScheduler` interface |
| `lib/engine/refill_engine.dart` | The pipeline: events → repository → planner → scheduler |
| `test/core/*_test.dart`, `test/data/*_test.dart`, `test/engine/*_test.dart` | Tests mirroring `lib/` |
| `test/support/fake_scheduler.dart` | Records every plan handed to the scheduler |

---

### Task 1: Scaffold the Flutter project

**Files:**
- Create: Flutter project in `D:\Projects\Owned\Refill` (existing `docs/` stays)
- Modify: `lib/main.dart`
- Delete: `test/widget_test.dart`
- Create: `LICENSE`

- [ ] **Step 1: Create the project in place**

```powershell
flutter create --org dev.erikfazlla --project-name refill --platforms android,ios .
```

Expected: ends with `All done!`. `docs/` is untouched.

- [ ] **Step 2: Add dependencies**

```powershell
flutter pub add drift drift_flutter
flutter pub add --dev drift_dev build_runner
```

Expected: both finish with `Changed N dependencies!`.

- [ ] **Step 3: Replace the counter demo**

Delete `test/widget_test.dart`. Replace `lib/main.dart` with:

```dart
import 'package:flutter/material.dart';

void main() => runApp(const RefillApp());

class RefillApp extends StatelessWidget {
  const RefillApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
        title: 'Refill',
        home: Scaffold(body: Center(child: Text('Refill'))),
      );
}
```

- [ ] **Step 4: Add MIT licence**

Create `LICENSE`:

```
MIT License

Copyright (c) 2026 Erik Fazlla

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

- [ ] **Step 5: Verify**

```powershell
flutter analyze
```

Expected: `No issues found!`

- [ ] **Step 6: Commit**

```powershell
git add -A
git commit -m "chore: scaffold Flutter project with drift" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: Core models

**Files:**
- Create: `lib/core/models.dart`
- Test: `test/core/models_test.dart`

- [ ] **Step 1: Write the failing test**

`test/core/models_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';

void main() {
  test('weekday mask round-trips', () {
    const days = {1, 3, 7}; // Mon, Wed, Sun
    final mask = weekdaysToMask(days);
    expect(mask, 1 | 4 | 64);
    expect(maskToWeekdays(mask), days);
  });

  test('every day mask contains all weekdays', () {
    expect(maskToWeekdays(everyDayMask), {1, 2, 3, 4, 5, 6, 7});
  });

  test('settings default snooze is 30 minutes', () {
    const s = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);
    expect(s.snoozeMinutes, 30);
  });
}
```

- [ ] **Step 2: Run it to verify it fails**

Run: `flutter test test/core/models_test.dart`
Expected: FAIL, `Target of URI doesn't exist: 'package:refill/core/models.dart'`.

- [ ] **Step 3: Implement**

`lib/core/models.dart`:

```dart
/// User settings the planner needs. Times are minutes from midnight.
class RefillSettings {
  const RefillSettings({
    required this.bottleMl,
    required this.goalMl,
    required this.wakeMinute,
    required this.sleepMinute,
    this.snoozeMinutes = 30,
  });

  final int bottleMl;
  final int goalMl;
  final int wakeMinute;
  final int sleepMinute;
  final int snoozeMinutes;
}

enum IntakeSource { bottle, quick, dayEndFix }

enum SupplementStatus { taken, skipped }

enum NotificationKind { checkpoint, nudge, supplement, merged, dayEnd, goalReached }

/// A supplement as the planner sees it. [weekdays] uses DateTime.weekday (1 = Monday … 7 = Sunday).
class SupplementSpec {
  const SupplementSpec({
    required this.id,
    required this.name,
    required this.dose,
    required this.minuteOfDay,
    required this.weekdays,
  });

  final int id;
  final String name;
  final String dose;
  final int minuteOfDay;
  final Set<int> weekdays;
}

const everyDayMask = 127;

int weekdaysToMask(Set<int> weekdays) =>
    weekdays.fold(0, (mask, d) => mask | (1 << (d - 1)));

Set<int> maskToWeekdays(int mask) => {
      for (var d = 1; d <= 7; d++)
        if (mask & (1 << (d - 1)) != 0) d,
    };
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/core/models_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/core/models.dart test/core/models_test.dart
git commit -m "feat(core): add value models and weekday mask" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: Logical day and reminder window

**Files:**
- Create: `lib/core/day_window.dart`
- Test: `test/core/day_window_test.dart`

Rules (spec §4.5, §5): logical day starts at wake time. Reminder window is `wake + 30 min` to `sleep − 60 min`. Day-end check at `sleep − 30 min`. Sleep at or before wake means sleep is after midnight.

- [ ] **Step 1: Write the failing test**

`test/core/day_window_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/day_window.dart';

void main() {
  group('logicalDayFor', () {
    test('after wake belongs to same date', () {
      expect(logicalDayFor(DateTime(2026, 12, 8, 7, 0), 420), DateTime(2026, 12, 8));
      expect(logicalDayFor(DateTime(2026, 12, 8, 23, 59), 420), DateTime(2026, 12, 8));
    });

    test('before wake belongs to previous date', () {
      expect(logicalDayFor(DateTime(2026, 12, 9, 1, 0), 420), DateTime(2026, 12, 8));
      expect(logicalDayFor(DateTime(2026, 12, 9, 6, 59), 420), DateTime(2026, 12, 8));
    });

    test('crosses month boundary', () {
      expect(logicalDayFor(DateTime(2027, 1, 1, 2, 0), 420), DateTime(2026, 12, 31));
    });
  });

  group('DayWindow', () {
    test('normal day 07:00–23:00', () {
      final w = DayWindow(logicalDay: DateTime(2026, 12, 8), wakeMinute: 420, sleepMinute: 1380);
      expect(w.reminderStart, DateTime(2026, 12, 8, 7, 30));
      expect(w.reminderEnd, DateTime(2026, 12, 8, 22, 0));
      expect(w.dayEndCheck, DateTime(2026, 12, 8, 22, 30));
      expect(w.at(1440 + 60), DateTime(2026, 12, 9, 1, 0));
    });

    test('sleep after midnight 10:00–01:00', () {
      final w = DayWindow(logicalDay: DateTime(2026, 12, 8), wakeMinute: 600, sleepMinute: 60);
      expect(w.reminderStart, DateTime(2026, 12, 8, 10, 30));
      expect(w.reminderEnd, DateTime(2026, 12, 9, 0, 0));
      expect(w.dayEndCheck, DateTime(2026, 12, 9, 0, 30));
    });
  });
}
```

- [ ] **Step 2: Run it to verify it fails**

Run: `flutter test test/core/day_window_test.dart`
Expected: FAIL, `Target of URI doesn't exist`.

- [ ] **Step 3: Implement**

`lib/core/day_window.dart`:

```dart
/// The logical day an instant belongs to: the calendar date, or the previous
/// date if the instant is before wake time.
DateTime logicalDayFor(DateTime at, int wakeMinute) {
  final minutes = at.hour * 60 + at.minute;
  final shift = minutes < wakeMinute ? 1 : 0;
  return DateTime(at.year, at.month, at.day - shift);
}

/// Key instants of one logical day.
class DayWindow {
  DayWindow({required this.logicalDay, required this.wakeMinute, required this.sleepMinute});

  final DateTime logicalDay;
  final int wakeMinute;
  final int sleepMinute;

  int get _sleep => sleepMinute <= wakeMinute ? sleepMinute + 1440 : sleepMinute;

  /// Local instant [minute] minutes after the logical day's midnight (may exceed 1440).
  DateTime at(int minute) =>
      DateTime(logicalDay.year, logicalDay.month, logicalDay.day, 0, minute);

  DateTime get reminderStart => at(wakeMinute + 30);
  DateTime get reminderEnd => at(_sleep - 60);
  DateTime get dayEndCheck => at(_sleep - 30);
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/core/day_window_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/core/day_window.dart test/core/day_window_test.dart
git commit -m "feat(core): logical day and reminder window" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: Bottle level model

**Files:**
- Create: `lib/core/bottle.dart`
- Test: `test/core/bottle_test.dart`

Rules (spec §5): level `L` is a fraction 0–1. `Empty` logs `L × B` and sets `L = 1` (refilled). `½` logs `(L − 0.5) × B` if `L > 0.5`. `Later` logs nothing. Day-end answer logs `(L − reported) × B` if positive and sets `L = reported`.

- [ ] **Step 1: Write the failing test**

`test/core/bottle_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/bottle.dart';

void main() {
  group('applyBottleAnswer', () {
    test('empty from full logs whole bottle and refills', () {
      final u = applyBottleAnswer(level: 1.0, answer: BottleAnswer.empty, bottleMl: 750);
      expect(u.loggedMl, 750);
      expect(u.levelAfter, 1.0);
    });

    test('empty from half logs half', () {
      final u = applyBottleAnswer(level: 0.5, answer: BottleAnswer.empty, bottleMl: 750);
      expect(u.loggedMl, 375);
      expect(u.levelAfter, 1.0);
    });

    test('half from full logs half', () {
      final u = applyBottleAnswer(level: 1.0, answer: BottleAnswer.half, bottleMl: 750);
      expect(u.loggedMl, 375);
      expect(u.levelAfter, 0.5);
    });

    test('half when already at or below half logs nothing', () {
      final u = applyBottleAnswer(level: 0.5, answer: BottleAnswer.half, bottleMl: 750);
      expect(u.loggedMl, 0);
      expect(u.levelAfter, 0.5);
    });

    test('later logs nothing', () {
      final u = applyBottleAnswer(level: 1.0, answer: BottleAnswer.later, bottleMl: 750);
      expect(u.loggedMl, 0);
      expect(u.levelAfter, 1.0);
    });
  });

  group('applyDayEndLevel', () {
    test('full bottle reported a quarter left logs three quarters', () {
      final u = applyDayEndLevel(level: 1.0, reportedLevel: 0.25, bottleMl: 750);
      expect(u.loggedMl, 563); // 562.5 rounds up
      expect(u.levelAfter, 0.25);
    });

    test('reported higher than known logs nothing but trusts the report', () {
      final u = applyDayEndLevel(level: 0.5, reportedLevel: 1.0, bottleMl: 750);
      expect(u.loggedMl, 0);
      expect(u.levelAfter, 1.0);
    });
  });

  group('levelAfterDrinking', () {
    test('within one bottle', () {
      expect(levelAfterDrinking(level: 1.0, drinkMl: 375, bottleMl: 750), closeTo(0.5, 1e-9));
    });

    test('exactly finishing the bottle is empty', () {
      expect(levelAfterDrinking(level: 1.0, drinkMl: 750, bottleMl: 750), closeTo(0.0, 1e-9));
    });

    test('crossing a refill', () {
      expect(levelAfterDrinking(level: 1.0, drinkMl: 1125, bottleMl: 750), closeTo(0.5, 1e-9));
      expect(levelAfterDrinking(level: 1.0, drinkMl: 2000, bottleMl: 750), closeTo(250 / 750, 1e-9));
    });
  });
}
```

- [ ] **Step 2: Run it to verify it fails**

Run: `flutter test test/core/bottle_test.dart`
Expected: FAIL, `Target of URI doesn't exist`.

- [ ] **Step 3: Implement**

`lib/core/bottle.dart`:

```dart
enum BottleAnswer { empty, half, later }

class BottleUpdate {
  const BottleUpdate(this.loggedMl, this.levelAfter);

  final int loggedMl;
  final double levelAfter;
}

BottleUpdate applyBottleAnswer({
  required double level,
  required BottleAnswer answer,
  required int bottleMl,
}) {
  switch (answer) {
    case BottleAnswer.empty:
      return BottleUpdate((level * bottleMl).round(), 1.0);
    case BottleAnswer.half:
      if (level > 0.5) return BottleUpdate(((level - 0.5) * bottleMl).round(), 0.5);
      return BottleUpdate(0, level);
    case BottleAnswer.later:
      return BottleUpdate(0, level);
  }
}

BottleUpdate applyDayEndLevel({
  required double level,
  required double reportedLevel,
  required int bottleMl,
}) {
  final drunk = ((level - reportedLevel) * bottleMl).round();
  return BottleUpdate(drunk > 0 ? drunk : 0, reportedLevel);
}

/// Level the bottle shows after drinking [drinkMl] from [level], refilling to
/// full whenever it runs out. Exactly empty returns 0.
double levelAfterDrinking({
  required double level,
  required int drinkMl,
  required int bottleMl,
}) {
  var remaining = level * bottleMl - drinkMl;
  while (remaining < 0) {
    remaining += bottleMl;
  }
  return remaining / bottleMl;
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/core/bottle_test.dart`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/core/bottle.dart test/core/bottle_test.dart
git commit -m "feat(core): bottle level model" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: Planner — water checkpoints

**Files:**
- Create: `lib/core/planner.dart`
- Test: `test/core/planner_checkpoints_test.dart`

Algorithm (spec §5):
1. `from = max(now, reminderStart)`, `minutesLeft = reminderEnd − from`. No checkpoints if goal reached or `minutesLeft ≤ 0`.
2. `reachable = min(remaining, floor(800 × minutesLeft / 60))`.
3. `step = B / 2`; `n0 = ceil(reachable / step)`; `n = min(n0, 12, minutesLeft ~/ 30)`. If `n < n0`, `step = reachable / n`.
4. If `n > 1` and the last share `reachable − (n−1) × step` is less than `step / 2`, fold it in: `n −= 1`.
5. Checkpoint `k` (1-based) targets `consumed + min(round(k × step), reachable)`; the last always targets `consumed + reachable`. Its time is `from + round(minutesLeft × (target − consumed) / reachable)` minutes.
6. `projectedTotalMl = consumed + reachable`.

Worked example used by the tests: goal 2000, bottle 750, wake 07:00, sleep 23:00 → window 07:30–22:00 (870 min).

- [ ] **Step 1: Write the failing test**

`test/core/planner_checkpoints_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/core/planner.dart';

const settings = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);
final day = DateTime(2026, 12, 8);
DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);

Plan plan({
  required DateTime now,
  int consumed = 0,
  double level = 1.0,
  RefillSettings s = settings,
}) =>
    buildPlan(PlanInput(
      settings: s,
      logicalDay: day,
      now: now,
      consumedMl: consumed,
      bottleLevel: level,
      supplements: const [],
      doneSupplementIds: const {},
    ));

void main() {
  test('fresh day: half-bottle checkpoints, last at window end', () {
    final p = plan(now: t(7, 0));
    expect(p.checkpoints.map((c) => c.targetTotalMl), [375, 750, 1125, 1500, 2000]);
    expect(p.checkpoints.map((c) => c.at),
        [t(10, 13), t(12, 56), t(15, 39), t(18, 23), t(22, 0)]);
    expect(p.checkpoints.map((c) => c.targetLevel).toList(),
        [closeTo(0.5, 1e-9), closeTo(0.0, 1e-9), closeTo(0.5, 1e-9), closeTo(0.0, 1e-9), closeTo(1 / 3, 1e-9)]);
    expect(p.projectedTotalMl, 2000);
    expect(p.goalReached, isFalse);
  });

  test('ahead of pace: fewer, wider-spaced checkpoints', () {
    final p = plan(now: t(10, 0), consumed: 1125);
    expect(p.checkpoints.map((c) => c.targetTotalMl), [1500, 2000]);
    expect(p.checkpoints.map((c) => c.at), [t(15, 9), t(22, 0)]);
  });

  test('behind pace: tighter gaps, never under 30 minutes', () {
    final p = plan(now: t(18, 0), consumed: 375, level: 0.5);
    expect(p.checkpoints.map((c) => c.targetTotalMl), [750, 1125, 1500, 2000]);
    expect(p.checkpoints.map((c) => c.at), [t(18, 55), t(19, 51), t(20, 46), t(22, 0)]);
    var prev = t(18, 0);
    for (final c in p.checkpoints) {
      expect(c.at.difference(prev).inMinutes, greaterThanOrEqualTo(30));
      prev = c.at;
    }
  });

  test('pace cap: cannot catch up, projects honestly', () {
    final p = plan(now: t(21, 0), consumed: 500);
    expect(p.checkpoints.map((c) => c.targetTotalMl), [900, 1300]);
    expect(p.checkpoints.map((c) => c.at), [t(21, 30), t(22, 0)]);
    expect(p.projectedTotalMl, 1300);
    expect(p.goalReached, isFalse);
  });

  test('goal reached: no water checkpoints', () {
    final p = plan(now: t(15, 0), consumed: 2000);
    expect(p.checkpoints, isEmpty);
    expect(p.goalReached, isTrue);
    expect(p.projectedTotalMl, 2000);
  });

  test('after reminder window: no checkpoints, projection is what was drunk', () {
    final p = plan(now: t(22, 10), consumed: 1000);
    expect(p.checkpoints, isEmpty);
    expect(p.projectedTotalMl, 1000);
  });

  test('small bottle, big goal: capped at 12 checkpoints with larger steps', () {
    const s = RefillSettings(bottleMl: 330, goalMl: 3000, wakeMinute: 420, sleepMinute: 1380);
    final p = plan(now: t(7, 0), s: s);
    expect(p.checkpoints, hasLength(12));
    expect(p.checkpoints.first.targetTotalMl, 250);
    expect(p.checkpoints.last.targetTotalMl, 3000);
    expect(p.checkpoints.last.at, t(22, 0));
  });
}
```

- [ ] **Step 2: Run it to verify it fails**

Run: `flutter test test/core/planner_checkpoints_test.dart`
Expected: FAIL, `Target of URI doesn't exist`.

- [ ] **Step 3: Implement**

`lib/core/planner.dart`:

```dart
import 'dart:math' as math;

import 'bottle.dart';
import 'day_window.dart';
import 'models.dart';

const maxCheckpoints = 12;
const minGapMinutes = 30;
const maxMlPerHour = 800;

class PlanInput {
  const PlanInput({
    required this.settings,
    required this.logicalDay,
    required this.now,
    required this.consumedMl,
    required this.bottleLevel,
    required this.supplements,
    required this.doneSupplementIds,
  });

  final RefillSettings settings;
  final DateTime logicalDay;
  final DateTime now;
  final int consumedMl;
  final double bottleLevel;
  final List<SupplementSpec> supplements;
  final Set<int> doneSupplementIds;
}

class Checkpoint {
  const Checkpoint({required this.at, required this.targetTotalMl, required this.targetLevel});

  final DateTime at;
  final int targetTotalMl;

  /// Bottle level (0–1) the user should be at, given refills along the way.
  final double targetLevel;
}

class SupplementReminder {
  const SupplementReminder({
    required this.supplementId,
    required this.at,
    this.mergedCheckpointIndex,
  });

  final int supplementId;
  final DateTime at;

  /// Index into [Plan.checkpoints] when merged into a water reminder.
  final int? mergedCheckpointIndex;
}

class Plan {
  const Plan({
    required this.checkpoints,
    required this.supplements,
    required this.dayEndCheckAt,
    required this.projectedTotalMl,
    required this.goalReached,
  });

  final List<Checkpoint> checkpoints;
  final List<SupplementReminder> supplements;
  final DateTime? dayEndCheckAt;
  final int projectedTotalMl;
  final bool goalReached;
}

Plan buildPlan(PlanInput input) {
  final s = input.settings;
  final window = DayWindow(
    logicalDay: input.logicalDay,
    wakeMinute: s.wakeMinute,
    sleepMinute: s.sleepMinute,
  );
  final remaining = s.goalMl - input.consumedMl;
  final goalReached = remaining <= 0;

  final checkpoints = goalReached
      ? <Checkpoint>[]
      : _checkpoints(input, window, remaining);
  final projected = checkpoints.isEmpty
      ? input.consumedMl
      : checkpoints.last.targetTotalMl;

  return Plan(
    checkpoints: checkpoints,
    supplements: const [],
    dayEndCheckAt: null,
    projectedTotalMl: math.max(projected, input.consumedMl),
    goalReached: goalReached,
  );
}

List<Checkpoint> _checkpoints(PlanInput input, DayWindow window, int remaining) {
  final s = input.settings;
  final from = input.now.isAfter(window.reminderStart) ? input.now : window.reminderStart;
  final minutesLeft = window.reminderEnd.difference(from).inMinutes;
  if (minutesLeft <= 0) return [];

  final reachable = math.min(remaining, (maxMlPerHour * minutesLeft / 60).floor());
  if (reachable <= 0) return [];

  var step = s.bottleMl / 2;
  final n0 = (reachable / step).ceil();
  var n = math.min(n0, math.min(maxCheckpoints, minutesLeft ~/ minGapMinutes));
  if (n < 1) return [];
  if (n < n0) step = reachable / n;
  if (n > 1 && reachable - (n - 1) * step < step / 2) n -= 1;

  return [
    for (var k = 1; k <= n; k++)
      _checkpoint(
        input: input,
        from: from,
        minutesLeft: minutesLeft,
        reachable: reachable,
        drink: k == n ? reachable : math.min((k * step).round(), reachable),
      ),
  ];
}

Checkpoint _checkpoint({
  required PlanInput input,
  required DateTime from,
  required int minutesLeft,
  required int reachable,
  required int drink,
}) =>
    Checkpoint(
      at: from.add(Duration(minutes: (minutesLeft * drink / reachable).round())),
      targetTotalMl: input.consumedMl + drink,
      targetLevel: levelAfterDrinking(
        level: input.bottleLevel,
        drinkMl: drink,
        bottleMl: input.settings.bottleMl,
      ),
    );
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/core/planner_checkpoints_test.dart`
Expected: `All tests passed!`

If a time assertion is off by one minute, check the rounding: `(870 * 1500 / 2000).round()` is `653` (Dart rounds .5 away from zero), giving 18:23. Fix the code, not the expected value, unless the spec rule itself disagrees.

- [ ] **Step 5: Commit**

```powershell
git add lib/core/planner.dart test/core/planner_checkpoints_test.dart
git commit -m "feat(core): adaptive water checkpoint planner" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: Planner — supplements and day-end check

**Files:**
- Modify: `lib/core/planner.dart` (`buildPlan` and a new `_supplements` function)
- Test: `test/core/planner_supplements_test.dart`

Rules (spec §5): a supplement fires at its time on its weekdays (a time before wake belongs to the next calendar date of the same logical day). Skip if already done today or already past. If a checkpoint is within ±30 min, merge: fire at the checkpoint's time with `mergedCheckpointIndex` set (nearest checkpoint wins). Day-end check at `sleep − 30 min` if still in the future and the goal is not reached.

2026-12-08 is a Tuesday (weekday 2). Fresh-day checkpoints (Task 5): 10:13, 12:56, 15:39, 18:23, 22:00.

- [ ] **Step 1: Write the failing test**

`test/core/planner_supplements_test.dart`:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/core/planner.dart';

const settings = RefillSettings(bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380);
final day = DateTime(2026, 12, 8); // Tuesday
DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);
const allDays = {1, 2, 3, 4, 5, 6, 7};

SupplementSpec sup(int id, int minute, {Set<int> days = allDays}) => SupplementSpec(
      id: id,
      name: 'S$id',
      dose: '1',
      minuteOfDay: minute,
      weekdays: days,
    );

Plan plan({
  required DateTime now,
  int consumed = 0,
  List<SupplementSpec> sups = const [],
  Set<int> done = const {},
}) =>
    buildPlan(PlanInput(
      settings: settings,
      logicalDay: day,
      now: now,
      consumedMl: consumed,
      bottleLevel: 1.0,
      supplements: sups,
      doneSupplementIds: done,
    ));

void main() {
  test('supplement near a checkpoint merges into it', () {
    final p = plan(now: t(7, 0), sups: [sup(1, 600)]); // 10:00, checkpoint 10:13
    expect(p.supplements, hasLength(1));
    expect(p.supplements.single.mergedCheckpointIndex, 0);
    expect(p.supplements.single.at, t(10, 13));
  });

  test('supplement far from checkpoints stands alone', () {
    final p = plan(now: t(7, 0), sups: [sup(1, 480)]); // 08:00
    expect(p.supplements.single.mergedCheckpointIndex, isNull);
    expect(p.supplements.single.at, t(8, 0));
  });

  test('wrong weekday is skipped', () {
    final p = plan(now: t(7, 0), sups: [sup(1, 480, days: {1, 3})]);
    expect(p.supplements, isEmpty);
  });

  test('already taken today is skipped', () {
    final p = plan(now: t(7, 0), sups: [sup(1, 480)], done: {1});
    expect(p.supplements, isEmpty);
  });

  test('past supplement time is skipped', () {
    final p = plan(now: t(9, 0), sups: [sup(1, 480)]);
    expect(p.supplements, isEmpty);
  });

  test('time before wake fires on the next calendar date and checks its weekday', () {
    final wednesdayOnly = plan(now: t(7, 0), sups: [sup(1, 360, days: {3})]); // 06:00
    expect(wednesdayOnly.supplements.single.at, DateTime(2026, 12, 9, 6, 0));
    final tuesdayOnly = plan(now: t(7, 0), sups: [sup(1, 360, days: {2})]);
    expect(tuesdayOnly.supplements, isEmpty);
  });

  test('supplements still remind after the water goal is reached', () {
    final p = plan(now: t(7, 0), consumed: 2000, sups: [sup(1, 600)]);
    expect(p.checkpoints, isEmpty);
    expect(p.supplements.single.at, t(10, 0));
    expect(p.supplements.single.mergedCheckpointIndex, isNull);
  });

  test('day-end check scheduled while in the future and goal not reached', () {
    expect(plan(now: t(7, 0)).dayEndCheckAt, t(22, 30));
    expect(plan(now: t(22, 40)).dayEndCheckAt, isNull);
    expect(plan(now: t(7, 0), consumed: 2000).dayEndCheckAt, isNull);
  });
}
```

- [ ] **Step 2: Run it to verify it fails**

Run: `flutter test test/core/planner_supplements_test.dart`
Expected: FAIL, supplement lists empty and `dayEndCheckAt` null.

- [ ] **Step 3: Implement**

In `lib/core/planner.dart`, replace the `return Plan(...)` at the end of `buildPlan` with:

```dart
  return Plan(
    checkpoints: checkpoints,
    supplements: _supplements(input, window, checkpoints),
    dayEndCheckAt: !goalReached && window.dayEndCheck.isAfter(input.now)
        ? window.dayEndCheck
        : null,
    projectedTotalMl: math.max(projected, input.consumedMl),
    goalReached: goalReached,
  );
```

Add at the end of the file:

```dart
const mergeWindowMinutes = 30;

List<SupplementReminder> _supplements(
  PlanInput input,
  DayWindow window,
  List<Checkpoint> checkpoints,
) {
  final reminders = <SupplementReminder>[];
  for (final sup in input.supplements) {
    if (input.doneSupplementIds.contains(sup.id)) continue;
    final minute = sup.minuteOfDay < input.settings.wakeMinute
        ? sup.minuteOfDay + 1440
        : sup.minuteOfDay;
    final at = window.at(minute);
    if (!sup.weekdays.contains(at.weekday)) continue;
    if (!at.isAfter(input.now)) continue;

    int? merged;
    var best = mergeWindowMinutes + 1;
    for (var i = 0; i < checkpoints.length; i++) {
      final gap = checkpoints[i].at.difference(at).inMinutes.abs();
      if (gap < best) {
        best = gap;
        merged = i;
      }
    }
    reminders.add(SupplementReminder(
      supplementId: sup.id,
      at: merged == null ? at : checkpoints[merged].at,
      mergedCheckpointIndex: merged,
    ));
  }
  return reminders;
}
```

- [ ] **Step 4: Run all core tests**

Run: `flutter test test/core`
Expected: `All tests passed!`

- [ ] **Step 5: Commit**

```powershell
git add lib/core/planner.dart test/core/planner_supplements_test.dart
git commit -m "feat(core): supplement reminders, merging and day-end check" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 7: Drift database and repository

**Files:**
- Create: `lib/data/database.dart`, `lib/data/refill_repository.dart`
- Generated: `lib/data/database.g.dart` (committed)
- Test: `test/data/refill_repository_test.dart`

Rules: one settings row (id 1); no row means onboarding not done. A logical day's bottle level is the latest entry's `bottleLevelAfter`, or 1.0 if none (spec §5: the bottle is assumed full each morning). PersonalOS uses `NativeDatabase.memory()` in `flutter test` on this machine without extra setup; same here.

- [ ] **Step 1: Write the database**

`lib/data/database.dart`:

```dart
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../core/models.dart';

part 'database.g.dart';

@DataClassName('SettingsRow')
class SettingsTable extends Table {
  @override
  String get tableName => 'settings';

  IntColumn get id => integer().withDefault(const Constant(1))();
  IntColumn get bottleMl => integer()();
  IntColumn get goalMl => integer()();
  IntColumn get wakeMinute => integer()();
  IntColumn get sleepMinute => integer()();
  IntColumn get snoozeMinutes => integer().withDefault(const Constant(30))();
  IntColumn get weightKg => integer().nullable()();
  TextColumn get unit => text().withDefault(const Constant('ml'))();
  BoolColumn get remindersEnabled => boolean().withDefault(const Constant(true))();
  DateTimeColumn get quietUntil => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('IntakeRow')
class IntakeEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get logicalDay => dateTime()();
  DateTimeColumn get at => dateTime()();
  IntColumn get ml => integer()();
  TextColumn get source => textEnum<IntakeSource>()();
  RealColumn get bottleLevelAfter => real().nullable()();
}

@DataClassName('SupplementRow')
class Supplements extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get dose => text()();
  IntColumn get minuteOfDay => integer()();
  IntColumn get weekdaysMask => integer()();
  BoolColumn get active => boolean().withDefault(const Constant(true))();
}

@DataClassName('SupplementLogRow')
class SupplementLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get supplementId => integer().references(Supplements, #id)();
  DateTimeColumn get logicalDay => dateTime()();
  TextColumn get status => textEnum<SupplementStatus>()();
  DateTimeColumn get at => dateTime()();
}

@DataClassName('NotificationLogRow')
class NotificationLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => textEnum<NotificationKind>()();
  IntColumn get refId => integer().nullable()();
  DateTimeColumn get scheduledAt => dateTime()();
  DateTimeColumn get answeredAt => dateTime().nullable()();
  BoolColumn get nudged => boolean().withDefault(const Constant(false))();
}

@DriftDatabase(tables: [SettingsTable, IntakeEntries, Supplements, SupplementLogs, NotificationLogs])
class RefillDatabase extends _$RefillDatabase {
  RefillDatabase(super.executor);

  /// The on-device database used by the app.
  factory RefillDatabase.open() => RefillDatabase(driftDatabase(name: 'refill'));

  @override
  int get schemaVersion => 1;
}
```

- [ ] **Step 2: Generate code**

```powershell
dart run build_runner build --delete-conflicting-outputs
```

Expected: `Built with build_runner` and a new `lib/data/database.g.dart`.

- [ ] **Step 3: Write the failing repository test**

`test/data/refill_repository_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/models.dart';
import 'package:refill/data/database.dart';
import 'package:refill/data/refill_repository.dart';

void main() {
  late RefillDatabase db;
  late RefillRepository repo;
  final day = DateTime(2026, 12, 8);
  final nextDay = DateTime(2026, 12, 9);

  setUp(() {
    db = RefillDatabase(NativeDatabase.memory());
    repo = RefillRepository(db);
  });
  tearDown(() => db.close());

  test('settings: null before onboarding, round-trips after save', () async {
    expect(await repo.loadSettings(), isNull);
    await repo.saveSettings(const RefillSettings(
        bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380, snoozeMinutes: 15));
    final s = (await repo.loadSettings())!;
    expect([s.bottleMl, s.goalMl, s.wakeMinute, s.sleepMinute, s.snoozeMinutes],
        [750, 2000, 420, 1380, 15]);

    await repo.saveSettings(const RefillSettings(
        bottleMl: 1000, goalMl: 2500, wakeMinute: 420, sleepMinute: 1380));
    expect((await repo.loadSettings())!.bottleMl, 1000);
  });

  test('consumed sums only the given logical day', () async {
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 9), ml: 375, source: IntakeSource.bottle, bottleLevelAfter: 0.5);
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 10), ml: 250, source: IntakeSource.quick);
    await repo.addIntake(logicalDay: nextDay, at: DateTime(2026, 12, 9, 9), ml: 500, source: IntakeSource.quick);
    expect(await repo.consumedMl(day), 625);
    expect(await repo.consumedMl(nextDay), 500);
  });

  test('bottle level: 1.0 when unknown, else latest known level', () async {
    expect(await repo.bottleLevel(day), 1.0);
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 9), ml: 375, source: IntakeSource.bottle, bottleLevelAfter: 0.5);
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 10), ml: 250, source: IntakeSource.quick);
    expect(await repo.bottleLevel(day), 0.5);
    await repo.addIntake(logicalDay: day, at: DateTime(2026, 12, 8, 11), ml: 375, source: IntakeSource.bottle, bottleLevelAfter: 1.0);
    expect(await repo.bottleLevel(day), 1.0);
    expect(await repo.bottleLevel(nextDay), 1.0);
  });

  test('supplements: active list and done-today ids', () async {
    final vitD = await repo.addSupplement(name: 'Vitamin D', dose: '1000 IU', minuteOfDay: 540, weekdays: {1, 2, 3, 4, 5, 6, 7});
    final mag = await repo.addSupplement(name: 'Magnesium', dose: '200 mg', minuteOfDay: 1260, weekdays: {1, 3, 5});
    final list = await repo.activeSupplements();
    expect(list.map((s) => s.name), ['Vitamin D', 'Magnesium']);
    expect(list.last.weekdays, {1, 3, 5});

    await repo.setSupplementActive(mag, active: false);
    expect((await repo.activeSupplements()).map((s) => s.id), [vitD]);

    await repo.logSupplement(supplementId: vitD, logicalDay: day, status: SupplementStatus.taken, at: DateTime(2026, 12, 8, 9));
    expect(await repo.doneSupplementIds(day), {vitD});
    expect(await repo.doneSupplementIds(nextDay), isEmpty);
  });
}
```

- [ ] **Step 4: Run it to verify it fails**

Run: `flutter test test/data/refill_repository_test.dart`
Expected: FAIL, `Target of URI doesn't exist: 'package:refill/data/refill_repository.dart'`.

- [ ] **Step 5: Implement the repository**

`lib/data/refill_repository.dart`:

```dart
import 'package:drift/drift.dart';

import '../core/models.dart';
import 'database.dart';

class RefillRepository {
  RefillRepository(this._db);

  final RefillDatabase _db;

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
          ));

  Future<void> addIntake({
    required DateTime logicalDay,
    required DateTime at,
    required int ml,
    required IntakeSource source,
    double? bottleLevelAfter,
  }) =>
      _db.into(_db.intakeEntries).insert(IntakeEntriesCompanion.insert(
            logicalDay: logicalDay,
            at: at,
            ml: ml,
            source: source,
            bottleLevelAfter: Value(bottleLevelAfter),
          ));

  Future<int> consumedMl(DateTime logicalDay) async {
    final rows = await (_db.select(_db.intakeEntries)
          ..where((t) => t.logicalDay.equals(logicalDay)))
        .get();
    return rows.fold<int>(0, (sum, r) => sum + r.ml);
  }

  Future<double> bottleLevel(DateTime logicalDay) async {
    final row = await (_db.select(_db.intakeEntries)
          ..where((t) => t.logicalDay.equals(logicalDay) & t.bottleLevelAfter.isNotNull())
          ..orderBy([(t) => OrderingTerm.desc(t.at), (t) => OrderingTerm.desc(t.id)])
          ..limit(1))
        .getSingleOrNull();
    return row?.bottleLevelAfter ?? 1.0;
  }

  Future<int> addSupplement({
    required String name,
    required String dose,
    required int minuteOfDay,
    required Set<int> weekdays,
  }) =>
      _db.into(_db.supplements).insert(SupplementsCompanion.insert(
            name: name,
            dose: dose,
            minuteOfDay: minuteOfDay,
            weekdaysMask: weekdaysToMask(weekdays),
          ));

  Future<void> setSupplementActive(int id, {required bool active}) =>
      (_db.update(_db.supplements)..where((t) => t.id.equals(id)))
          .write(SupplementsCompanion(active: Value(active)));

  Future<List<SupplementSpec>> activeSupplements() async {
    final rows = await (_db.select(_db.supplements)
          ..where((t) => t.active.equals(true))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    return [
      for (final r in rows)
        SupplementSpec(
          id: r.id,
          name: r.name,
          dose: r.dose,
          minuteOfDay: r.minuteOfDay,
          weekdays: maskToWeekdays(r.weekdaysMask),
        ),
    ];
  }

  Future<void> logSupplement({
    required int supplementId,
    required DateTime logicalDay,
    required SupplementStatus status,
    required DateTime at,
  }) =>
      _db.into(_db.supplementLogs).insert(SupplementLogsCompanion.insert(
            supplementId: supplementId,
            logicalDay: logicalDay,
            status: status,
            at: at,
          ));

  /// Supplements taken or skipped on [logicalDay]: both stop the reminder.
  Future<Set<int>> doneSupplementIds(DateTime logicalDay) async {
    final rows = await (_db.select(_db.supplementLogs)
          ..where((t) => t.logicalDay.equals(logicalDay)))
        .get();
    return {for (final r in rows) r.supplementId};
  }
}
```

- [ ] **Step 6: Run test to verify it passes**

Run: `flutter test test/data/refill_repository_test.dart`
Expected: `All tests passed!`

If it fails with `Failed to load dynamic library 'sqlite3.dll'`: compare `pubspec.yaml` with `D:\Projects\Owned\PersonalOS\pubspec.yaml` (which runs the same kind of test on this machine) and add whatever sqlite-related dependency it has that Refill lacks. Do not change test code to work around it.

- [ ] **Step 7: Commit**

```powershell
git add lib/data test/data pubspec.yaml pubspec.lock
git commit -m "feat(data): drift schema and repository" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 8: Engine pipeline with fake scheduler

**Files:**
- Create: `lib/engine/reminder_scheduler.dart`, `lib/engine/refill_engine.dart`
- Create: `test/support/fake_scheduler.dart`
- Test: `test/engine/refill_engine_test.dart`

Rules (spec §4.3): every event writes, then `replan()` builds the plan and passes it to the scheduler. `Later` writes nothing and does not replan (Plan 2's notification layer handles the snooze). No settings → no plan, scheduler untouched.

- [ ] **Step 1: Write the interface and fake**

`lib/engine/reminder_scheduler.dart`:

```dart
import '../core/planner.dart';

/// Turns a plan into OS notifications. Plan 2 provides the real implementation.
abstract interface class ReminderScheduler {
  /// Replace every scheduled Refill reminder with the ones in [plan].
  Future<void> apply(Plan plan);
}
```

`test/support/fake_scheduler.dart`:

```dart
import 'package:refill/core/planner.dart';
import 'package:refill/engine/reminder_scheduler.dart';

class FakeScheduler implements ReminderScheduler {
  final applied = <Plan>[];

  Plan get last => applied.last;

  @override
  Future<void> apply(Plan plan) async => applied.add(plan);
}
```

- [ ] **Step 2: Write the failing engine test**

`test/engine/refill_engine_test.dart`:

```dart
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:refill/core/bottle.dart';
import 'package:refill/core/models.dart';
import 'package:refill/data/database.dart';
import 'package:refill/data/refill_repository.dart';
import 'package:refill/engine/refill_engine.dart';

import '../support/fake_scheduler.dart';

void main() {
  late RefillDatabase db;
  late RefillRepository repo;
  late FakeScheduler scheduler;
  late DateTime now;
  late RefillEngine engine;
  final day = DateTime(2026, 12, 8);
  DateTime t(int h, int m) => DateTime(2026, 12, 8, h, m);

  setUp(() async {
    db = RefillDatabase(NativeDatabase.memory());
    repo = RefillRepository(db);
    scheduler = FakeScheduler();
    now = t(7, 0);
    engine = RefillEngine(repo: repo, scheduler: scheduler, now: () => now);
    await repo.saveSettings(const RefillSettings(
        bottleMl: 750, goalMl: 2000, wakeMinute: 420, sleepMinute: 1380));
  });
  tearDown(() => db.close());

  test('no settings: no plan, scheduler untouched', () async {
    final fresh = RefillDatabase(NativeDatabase.memory());
    final e = RefillEngine(repo: RefillRepository(fresh), scheduler: scheduler, now: () => now);
    expect(await e.replan(), isNull);
    expect(scheduler.applied, isEmpty);
    await fresh.close();
  });

  test('replan on a fresh day schedules the full plan', () async {
    final plan = (await engine.replan())!;
    expect(plan.checkpoints, hasLength(5));
    expect(scheduler.applied, hasLength(1));
  });

  test('half answer logs, lowers level, and replans from now', () async {
    now = t(10, 15);
    final plan = (await engine.answerBottle(BottleAnswer.half))!;
    expect(await repo.consumedMl(day), 375);
    expect(await repo.bottleLevel(day), 0.5);
    expect(plan.checkpoints.first.at.isAfter(now), isTrue);
    expect(plan.checkpoints.last.targetTotalMl, 2000);
    expect(scheduler.applied, hasLength(1));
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
    await engine.quickAdd(250);
    expect(await repo.consumedMl(day), 250);
    expect(await repo.bottleLevel(day), 1.0);
    expect(scheduler.last.checkpoints.last.targetTotalMl, 2000);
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

  test('reaching the goal empties the water plan', () async {
    now = t(20, 0);
    await engine.quickAdd(2000);
    expect(scheduler.last.goalReached, isTrue);
    expect(scheduler.last.checkpoints, isEmpty);
  });
}
```

- [ ] **Step 3: Run it to verify it fails**

Run: `flutter test test/engine/refill_engine_test.dart`
Expected: FAIL, `Target of URI doesn't exist: 'package:refill/engine/refill_engine.dart'`.

- [ ] **Step 4: Implement the engine**

`lib/engine/refill_engine.dart`:

```dart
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
  Future<Plan?> answerBottle(BottleAnswer answer) async {
    if (answer == BottleAnswer.later) return null;
    final s = await repo.loadSettings();
    if (s == null) return null;
    final now = _now();
    final day = logicalDayFor(now, s.wakeMinute);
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

  Future<Plan?> dayEndLevel(double reportedLevel) async {
    final s = await repo.loadSettings();
    if (s == null) return null;
    final now = _now();
    final day = logicalDayFor(now, s.wakeMinute);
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

  Future<Plan?> markSupplement(int supplementId, SupplementStatus status) async {
    final s = await repo.loadSettings();
    if (s == null) return null;
    final now = _now();
    await repo.logSupplement(
      supplementId: supplementId,
      logicalDay: logicalDayFor(now, s.wakeMinute),
      status: status,
      at: now,
    );
    return replan();
  }
}
```

- [ ] **Step 5: Run test to verify it passes**

Run: `flutter test test/engine/refill_engine_test.dart`
Expected: `All tests passed!`

- [ ] **Step 6: Commit**

```powershell
git add lib/engine test/engine test/support
git commit -m "feat(engine): event pipeline with scheduler interface" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 9: Full verification

- [ ] **Step 1: Analyze**

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 2: Run every test**

Run: `flutter test`
Expected: `All tests passed!` (47 tests).

- [ ] **Step 3: Confirm the core is plugin-free**

Run: `git grep -n "package:flutter\|package:drift" lib/core`
Expected: no output (exit code 1). `lib/core` must stay pure Dart.

- [ ] **Step 4: Commit anything left**

```powershell
git status --short
```

Expected: clean. If not, commit the remaining files with a message describing them.

---

## Spec coverage (Plan 1)

| Spec item | Task |
|---|---|
| §4 rule 1: pure planner | 5, 6, 9 (step 3) |
| §4 rule 2: scheduler interface | 8 |
| §4 rule 3: single pipeline | 8 |
| §4 rule 5: logical day at wake time | 3, 8 |
| §5 window, checkpoints, ahead/behind, cap, goal reached | 3, 5 |
| §5 bottle level model incl. day-end answer | 4, 8 |
| §5 supplements and merging | 6, 8 |
| §5 day-end check time | 6 |
| §6 data model | 7 |
| §9 planner, repository and pipeline tests | 2–8 |

## Review outcome (2026-12-08)

Independent review after Task 9. Fixed on this branch: late answers take an explicit `logicalDay`; `logicalDay` stored as `yyyymmdd` int (timezone-safe); float clamp in `levelAfterDrinking`; checkpoint times computed from unrounded amounts; added tests (1500 ml bottle, sleep after midnight, window boundaries, 30-min gap limit, late day-end and supplement taps). 54 tests.

Carried into Plan 2: (a) dedupe notification answers by notification id and retry only the replan, never the write; (b) schedule next morning's first checkpoint at day end / rollover; (c) goal-reached notification once per day via `notification_log`; (d) notifications must carry their logical day into `answerBottle` / `dayEndLevel` / `markSupplement`; (e) `Empty` assumes a refill: the button label and day-end sheet must make that explicit, or a non-refilled bottle overcounts a full bottle.

Deferred to Plan 2: nudge, snooze, goal-reached notification, notification buttons, background isolate, boot/timezone rescheduling, exact-alarm fallback, `notification_log` usage, Xiaomi checklist.
Deferred to Plan 3: all screens, history totals and streak, settings UI, weight-based goal suggestion.
