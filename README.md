# Refill

**A water and supplement reminder that tracks your bottle, not every glass.**

Most water trackers fail for two reasons: logging every glass is tedious, and the reminders turn into noise you end up muting. Refill asks one question instead: *how full is your bottle?* You set your bottle size and daily goal once. Refill plans the day as checkpoints, one every half bottle, and answers right from the notification (**Empty**, **½**, **Later**) reshape the rest of the plan. You get fewer reminders when you are ahead and tighter ones when you fall behind.

Fully offline: no account, no server, no ads. Health Connect sync stays on the phone and is off until you turn it on. Built with Flutter, Android first.

<p align="center">
  <img src="docs/screenshots/today.png" width="280" alt="Today screen: bottle gauge, next checkpoint and quick actions">
</p>

## Features

- **Bottle-based tracking.** Checkpoints every half bottle across your waking hours, laid out from your goal, wake time and bedtime.
- **Answer from the notification.** Empty, ½ or Later, without opening the app. The plan replans after every answer.
- **Adaptive reminders.** One nudge if you ignore a reminder, then quiet until the next checkpoint. Pause for the rest of the day with one tap.
- **Only when behind.** Optional: stay quiet while you are ahead of a steady pace. Today shows how many reminders were skipped.
- **Daily reminder limit.** Cap water reminders at 4, 6, 8 or 10 a day, spread evenly across the day.
- **Bottle time marks.** See when the water should be down to each quarter line, and print strips at your bottle's real height to tape on.
- **Quick add.** Glass 250 ml, coffee 200 ml or a custom amount, plus a "how full is it now?" check at the end of the day.
- **Supplements.** Name, dose, time and days of the week. Reminders merge with nearby water checkpoints so you are not pinged twice.
- **Supplement rules.** Mark one "with food" or "empty stomach", and keep two a few hours apart, with a warning and a one-tap fix when the times clash.
- **Pill counts.** Taking a dose counts down the pack, with a notification when stock runs low and when it runs out.
- **Multiple bottles.** Keep a home bottle and a work bottle and switch between them on Today.
- **Home-screen widget.** Today's total, the next checkpoint and two buttons that log water without opening the app.
- **Backup and restore.** Export everything to a JSON file (Drive, email, anywhere) and restore it on a new phone.
- **History.** 7- and 30-day charts with a goal line, any day drawn as bottles, a 30-day heatmap, daily average and goal streak.
- **Health Connect.** Optional: add what you drink to Health Connect.
- **Reliable on Xiaomi.** Built-in checks for notification permission, exact alarms, autostart and battery restrictions.

## Architecture

```
lib/
  core/      pure Dart: planner, pace, time marks, supplement rules, history
  data/      drift (SQLite) database, repository, backup codec
  engine/    RefillEngine: the single write path (write → replan → schedule)
  notify/    flutter_local_notifications scheduler, background action handler
  health/    Health Connect sync (append-only, one record per entry)
  widget/    home-screen widget sync and its tap queue
  features/  onboarding, today, supplements, history, time marks, settings
  ui/        theme, bottle gauge, printable marks strip, shared dialogs
```

- **One write path.** Every change, from the app, a notification button or the widget, goes through `RefillEngine`. It writes to the database, rebuilds the day's plan with the pure planner, then reschedules notifications and refreshes the widget.
- **Pure planner.** `core/` has no Flutter or plugin imports, so the scheduling rules are plain unit tests with an injected clock.
- **Background isolates.** Notification and widget buttons run in a background isolate that opens the same SQLite file (WAL mode, busy timeout) and runs the same engine, so they work with the app closed. A widget tap is saved to disk before anything else and logged once, so a killed process delays it but never loses it.
- **Stable reminders.** Reminder times are spaced from the last logged drink, not from the moment the app is opened, so opening Refill without drinking never postpones one.
- **Schema migrations.** drift with tested v1 → v2 → v3 migrations that keep existing data. Older backups restore with defaults for newer fields.

The design specs and implementation plans are in [`docs/`](docs/).

## Tests

186 tests across 29 files: planner and pace rules, reminder limits, engine replanning, database migrations, backup round-trips, Health Connect sync, stock alerts, the widget's tap queue, whole simulated days, and widget tests for every screen.

```powershell
flutter test
flutter analyze
```

## Build

Requires Flutter 3.44 or newer and the Android SDK with platform 37. The app runs on Android 8.0 (API 26) and newer.

```powershell
flutter pub get
flutter build apk --release
```

The APK lands in `build/app/outputs/flutter-apk/app-release.apk`. A ready-built APK is attached to each [release](https://github.com/Erik-Fazlla/Refill/releases).

To regenerate the drift database code after changing tables:

```powershell
dart run build_runner build
```

## Licence

Code: [MIT](LICENSE). Font: [Inter](https://rsms.me/inter/), SIL Open Font License 1.1 ([`assets/fonts/OFL.txt`](assets/fonts/OFL.txt)).

Refill is a habit tool, not medical advice. Ask a doctor about how much water or which supplements are right for you.
