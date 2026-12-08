# Refill — Design Spec

**Date:** 2026-12-08
**Status:** Approved design, pre-implementation
**Owner:** Erik
**Purpose:** Personal water + supplement reminder app; also a portfolio piece ("a real solution to a real problem").

## 1. Problem and concept

Water trackers fail for two reasons: logging every glass is tedious, and reminders become noise that users mute.

Refill tracks intake by **bottle**, not by glass. The user sets their bottle size and daily goal once. The app builds a daily plan of **checkpoints** (one per half bottle), reminds at each one, and asks how far the user got. Answers update the plan, so reminders adapt: fewer when ahead, tighter (within limits) when behind. A supplement module reminds about pills and merges with water reminders when they fall close together.

## 2. Decisions

| Topic | Decision |
|---|---|
| Platforms | Android first. Code kept iOS-safe (no Android-only APIs in core; stay under iOS 64 pending-notification limit). iOS build later via Mac or cloud Mac CI. |
| Connectivity | Fully offline. No account, no backend. |
| Stack | Flutter, Riverpod, drift (SQLite), fl_chart, flutter_local_notifications. |
| Reminder mechanism | Scheduled local notifications (`zonedSchedule`), replanned on every event. Exact alarms when granted, inexact fallback. |
| Ignored reminders | One nudge after 20 min, then quiet until next checkpoint. |
| Name | Refill |
| Location | `D:\Projects\Owned\Refill` |

## 3. Scope

**v1:**
- Onboarding: bottle size, daily goal (weight-based suggestion, editable), wake/sleep times, permissions + Xiaomi reliability screen.
- Daily plan with half-bottle checkpoints.
- Actionable notifications: `Empty`, `½`, `Later` (Android allows max 3 action buttons; `Later` snoozes by the default length, 30 min, configurable in Settings to 15/30/60).
- Adaptive replanning.
- Quick-add: glass (250 ml), coffee (200 ml), custom amount.
- Day-end bottle level check.
- Supplements: name, dose, time, days of week, mark taken/skipped, merged with nearby water checkpoints.
- History: 7- and 30-day chart, streak.
- Settings and a reminder self-check.

**Out of scope for v1 (v1.1+):** home-screen widget, pill counts and low-stock alerts, multiple bottles, export/backup, smartwatch, iOS build, any medical or drug-interaction advice.

## 4. Architecture

```
lib/
  core/planner/     pure Dart, no Flutter/plugin imports
  core/models/      Bottle, Goal, DayWindow, Checkpoint, IntakeEntry, Supplement
  data/             drift database + repositories (intake, settings, supplements, notification log)
  notify/           ReminderScheduler interface + flutter_local_notifications implementation,
                    background action handler
  features/
    onboarding/
    today/
    supplements/
    history/
    settings/
```

Rules:

1. `core/planner` depends on nothing outside `core/models`. Input: settings, today's entries, supplements, current time. Output: list of checkpoints and supplement reminders.
2. `notify/` is the only code that imports `flutter_local_notifications`. Everything else uses the `ReminderScheduler` interface (fake in tests).
3. **One pipeline** for every change: `write log → planner.plan() → scheduler.reschedule()`. Triggered by: notification answer, quick-add, settings change, supplement change, app start, day rollover, boot, timezone/time change.
4. Notification actions are handled in a background isolate that opens the DB, writes the entry, runs the same pipeline, and closes. No separate code path.
5. **Logical day** starts at the user's wake time, not midnight. An entry at 01:00 belongs to the previous logical day if before wake time.

## 5. Planner rules

Inputs: goal `G` (ml), bottle `B` (ml), wake `W`, sleep `S`, entries so far, now.

- **Reminder window:** `W + 30 min` to `S − 60 min`.
- **Initial plan:** checkpoints every `B/2` ml of cumulative target, count = `ceil(G / (B/2))`, spaced evenly across the window. Each checkpoint carries a cumulative target and a bottle-level target (e.g. "½ of bottle 2 by 12:10").
- **Bottle level model:** the app stores the last known level `L` of the current bottle (fraction 0–1, starts at 1 = full).
  - `Empty` → log `L × B`, then `L = 1` (assumed refilled).
  - `½` → if `L > 0.5`, log `(L − 0.5) × B`, then `L = 0.5`; otherwise log nothing.
  - `Later` → log nothing, snooze by the configured length (default 30 min).
  - Quick-add → log amount; `L` unchanged.
  - Day-end answer (`Empty / ¼ / ½ / ¾ / Full`) → log `(L − answer) × B` if positive, set `L = answer`.
- **Replan:** `remaining = G − consumed`. Spread `remaining` over the time left in the window in `B/2` steps.
  - Checkpoint times are proportional to the amount still to drink: `t_k = now + timeLeft × (target_k − consumed) / remaining`. Being ahead therefore widens gaps (fewer pings); being behind narrows them.
  - A final sliver smaller than half a step is folded into the previous checkpoint (no 5-minute gaps). Max 12 checkpoints per day; if more would be needed, steps grow beyond `B/2`.
  - Minimum gap 30 min, pace capped at 800 ml/hour. If the goal is unreachable under the cap, plan to the cap and expose a projection ("on track for 1.7 L") instead of adding reminders.
  - Goal reached → cancel remaining water reminders; send one "goal reached" notification.
- **Nudge:** a checkpoint unanswered after 20 min gets exactly one follow-up. After that, no more for that checkpoint; the next checkpoint replans.
- **Day-end check:** one notification at `S − 30 min` asking the bottle level. Five levels exceed the 3-button limit, so tapping it opens a quick sheet in the app with `Empty / ¼ / ½ / ¾ / Full`.
- **Supplements:** each has a fixed time and days of week. If a water checkpoint is within ±30 min, they merge into one notification ("Drink to ½ + Vitamin D 1000 IU") with buttons `Empty`, `½`, `Taken` (3-button limit; ignoring it triggers the normal nudge). Otherwise a standalone notification with `Taken` / `Skip`. Same single-nudge rule.
- **Notification budget:** max ~16 scheduled per day (well under the iOS 64 limit); schedule only the current logical day plus the next morning's first checkpoint.

## 6. Data model (drift)

- `settings`: bottle_ml, goal_ml, wake_time, sleep_time, weight_kg (nullable), unit (ml/oz), snooze_minutes (default 30), onboarding_done, reminders_enabled, quiet_until (nullable).
- `intake_entry`: id, logical_day, at, ml, source (`bottle` | `quick` | `day_end_fix`), bottle_level_after (nullable).
- `supplement`: id, name, dose, time, days_of_week (bitmask), active.
- `supplement_log`: id, supplement_id, logical_day, status (`taken` | `skipped`), at.
- `notification_log`: id, kind (`checkpoint` | `nudge` | `supplement` | `merged` | `day_end` | `goal_reached`), ref_id, scheduled_at, answered_at (nullable), nudged (bool).

Settings changes apply from the next replan; past days are not recalculated.

## 7. Screens

1. **Onboarding (4 steps):** bottle (presets 500/750/1000 ml + custom) → goal (suggestion 30–35 ml/kg if weight given, labelled as a guide, not medical advice) → wake/sleep → permissions (notifications, exact alarms; on Xiaomi/MIUI an extra card with autostart and battery-restriction deep links, plus a "send test notification" button).
2. **Today:** progress ring (ml / goal), bottle graphic at current level, next checkpoint card, quick-add buttons, today's supplements with checkboxes, pace line ("on track" / "on track for 1.7 L").
3. **Supplements:** list, add/edit form.
4. **History:** 7/30-day bar chart with goal line, streak (consecutive days ≥ 100% of goal).
5. **Settings:** edit onboarding values, quiet mode for today, reminders on/off, reliability self-check.

Visual direction is decided at build start via a design preview, not in this spec.

## 8. Error handling and reliability

- Reschedule on: app start, logical-day rollover, `BOOT_COMPLETED`, timezone/time change.
- Exact alarm permission denied → inexact scheduling; Settings shows "reminders may be a few minutes late".
- Notification permission denied → Today shows a banner; manual tracking still works.
- Background action failure (e.g. DB locked) → retry once, then record in `notification_log`. On next app open, the pipeline reconciles and replans. No silent data loss.
- Self-check screen: permission status, missed/late reminders over the last 7 days (from `notification_log`).

## 9. Testing

- **Planner:** table-driven unit tests: on pace, ahead, behind, goal reached, 800 ml/h cap and projection, odd bottle sizes (330, 1500), entries after midnight, logical-day rollover, day-end correction, supplement merge within/outside ±30 min, notification budget.
- **Repositories:** drift in-memory database.
- **Pipeline:** fake `ReminderScheduler`; assert event → expected notifications.
- **Widget tests:** onboarding flow, Today quick-add, supplement mark taken.
- **On-device checklist (Xiaomi):** reminders after reboot, app swiped away, battery saver on, notification buttons with the app closed, exact-alarm denied fallback. Real notification behaviour is only proven on a real phone.

## 10. Success criteria

- A full day of use on the Xiaomi with the app closed: every checkpoint fires (within 5 min if exact alarms are denied), buttons log correctly without opening the app, nudge fires once.
- Daily total on Today matches the sum of answers and quick-adds.
- Planner unit tests cover every rule in section 5.
- Repo is public-ready for the portfolio: README with problem, concept, screenshots, MIT licence.
