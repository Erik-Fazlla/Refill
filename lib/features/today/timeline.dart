import '../../core/supplement_rules.dart';
import '../../core/labels.dart';
import '../../engine/refill_engine.dart';

enum TimelineState { done, next, upcoming }

class TimelineItem {
  const TimelineItem({
    required this.at,
    required this.label,
    required this.state,
    this.supplementId,
    this.silent = false,
  });

  final DateTime at;
  final String label;
  final TimelineState state;

  /// Set for a supplement that can still be marked taken.
  final int? supplementId;

  /// A water checkpoint that will not notify (quiet mode or the budget).
  final bool silent;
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
      label: [sup.spec.name, if (sup.spec.dose.isNotEmpty) sup.spec.dose, ?timingLabel(sup.spec.timing)].join(' · '),
      state: sup.done ? TimelineState.done : TimelineState.upcoming,
      supplementId: sup.done ? null : sup.spec.id,
    ),
]..sort((a, b) => a.at.compareTo(b.at));
