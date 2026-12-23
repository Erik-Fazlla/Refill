import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../core/labels.dart';
import '../engine/refill_engine.dart';

const _androidProvider = 'dev.erikfazlla.refill.RefillWidgetProvider';

/// What the home-screen widget shows. All strings: the Android side reads
/// them from SharedPreferences without caring about int widths.
class WidgetState {
  const WidgetState({
    required this.total,
    required this.goal,
    required this.progress,
    required this.next,
    required this.dayEndsAt,
  });

  final String total;
  final String goal;

  /// 0–100.
  final int progress;
  final String next;

  /// When the logical day ends; after it the widget shows an empty day until
  /// the app replans.
  final DateTime dayEndsAt;

  Map<String, String> toData() => {
    'total': total,
    'goal': goal,
    'progress': '$progress',
    'next': next,
    'dayEndsAt': '${dayEndsAt.millisecondsSinceEpoch}',
  };
}

WidgetState widgetStateFor(TodaySnapshot snap) {
  final goal = snap.settings.goalMl;
  final next = snap.plan.checkpoints.isEmpty ? null : snap.plan.checkpoints.first;
  final reached = snap.consumedMl >= goal;
  final day = snap.logicalDay;
  return WidgetState(
    total: '${snap.consumedMl}',
    goal: 'of $goal ml',
    progress: (snap.consumedMl * 100 ~/ goal).clamp(0, 100),
    next: reached
        ? 'Goal reached'
        : next == null
        ? 'No more reminders today'
        : '${hhmm(next.at)} · ${checkpointTitle(next).toLowerCase()}',
    // The next logical day starts at wake time (see logicalDayFor).
    dayEndsAt: DateTime(day.year, day.month, day.day + 1, 0, snap.settings.wakeMinute),
  );
}

/// Push the latest state to the Android widget. Never throws: a widget that
/// is not on the home screen, or a missing plugin, must not break a write.
Future<void> pushHomeWidget(TodaySnapshot snap) async {
  try {
    for (final e in widgetStateFor(snap).toData().entries) {
      await HomeWidget.saveWidgetData<String>(e.key, e.value);
    }
    await HomeWidget.updateWidget(qualifiedAndroidName: _androidProvider);
  } catch (e) {
    debugPrint('home widget update failed: $e');
  }
}
