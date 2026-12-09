import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../core/bottle.dart';
import '../../core/labels.dart';
import '../../core/models.dart';
import '../../engine/refill_engine.dart';
import '../../ui/bottle_gauge.dart';
import '../marks/marks_screen.dart';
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
  static const _bottleHeight = 250.0;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final c = context.colors;
    final next = snap.plan.checkpoints.isEmpty ? null : snap.plan.checkpoints.first;
    final timeline = buildTimeline(snap);

    Future<void> act(Future<Object?> Function() write) async {
      HapticFeedback.lightImpact();
      await write();
      services.changed();
    }

    final level = (snap.bottleLevel * 100).round();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        // Spec §8: notifications denied → banner; manual tracking still works.
        FutureBuilder<bool>(
          future: services.platform.notificationsAllowed(),
          builder: (context, allowed) => allowed.data != false
              ? const SizedBox.shrink()
              : Card(
                  color: c.chip,
                  margin: const EdgeInsets.only(bottom: 16),
                  child: ListTile(
                    leading: Icon(Icons.notifications_off_outlined, color: c.onChip),
                    title: Text('Notifications are off', style: TextStyle(color: c.onChip)),
                    subtitle: Text(
                      'Refill cannot remind you. Tracking still works.',
                      style: TextStyle(color: c.onChip),
                    ),
                    trailing: TextButton(
                      onPressed: () => services.platform.requestNotifications().then((_) => services.changed()),
                      child: const Text('Allow'),
                    ),
                  ),
                ),
        ),
        TodayHeader(snap: snap),
        if (snap.skippedToday > 0 && snap.settings.remindersEnabled)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
            child: Row(
              children: [
                Icon(Icons.notifications_paused_outlined, size: 16, color: c.accent),
                const SizedBox(width: 6),
                Text(
                  '${snap.skippedToday} ${snap.skippedToday == 1 ? 'reminder' : 'reminders'} skipped today',
                  style: TextStyle(color: c.muted, fontSize: 13),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
            child: SizedBox(
              height: _bottleHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    key: const Key('openMarks'),
                    onTap: () => openTimeMarks(context),
                    child: BottleGauge(
                      level: snap.bottleLevel,
                      targetLevel: next?.targetLevel,
                      width: 96,
                      height: _bottleHeight,
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (snap.bottles.length > 1)
                              TextButton.icon(
                                key: const Key('bottleSwitch'),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  minimumSize: const Size(0, 32),
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () => _switchBottle(context, snap),
                                icon: const Icon(Icons.swap_horiz, size: 18),
                                label: Text(snap.activeBottle?.name ?? 'Bottle'),
                              )
                            else
                              Text(
                                snap.activeBottle?.name ?? 'Your bottle',
                                style: TextStyle(color: c.muted, fontSize: 13),
                              ),
                            const SizedBox(height: 2),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '$level%',
                                    style: TextStyle(
                                      color: c.ink,
                                      fontSize: 30,
                                      fontWeight: FontWeight.w600,
                                      height: 1.1,
                                    ),
                                  ),
                                  TextSpan(
                                    text: '  full',
                                    style: TextStyle(color: c.muted, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                            Text('${snap.settings.bottleMl} ml bottle', style: TextStyle(color: c.muted, fontSize: 13)),
                          ],
                        ),
                        if (next != null)
                          Positioned(
                            top: pillTop(next.targetLevel, _bottleHeight),
                            left: 0,
                            right: 0,
                            child: _NextPill(at: hhmm(next.at), title: checkpointTitle(next)),
                          )
                        else
                          Positioned(
                            top: 96,
                            left: 0,
                            right: 0,
                            child: Text(
                              snap.plan.goalReached ? 'Goal reached' : 'No more reminders today',
                              style: TextStyle(color: c.muted),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton.icon(
                onPressed: () => act(() => services.engine.answerBottle(BottleAnswer.empty)),
                icon: const Icon(Icons.autorenew, size: 20),
                label: const Text('Emptied & refilled'),
              ),
            ),
            const SizedBox(width: 10),
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                backgroundColor: c.chip,
                foregroundColor: c.onChip,
                padding: const EdgeInsets.symmetric(horizontal: 22),
              ),
              onPressed: () => act(() => services.engine.answerBottle(BottleAnswer.half)),
              child: const Text('At ½'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _QuickAction(
              icon: Icons.local_drink_outlined,
              label: '+ Glass 250',
              onTap: () => act(() => services.engine.quickAdd(250)),
            ),
            _QuickAction(
              icon: Icons.coffee_outlined,
              label: '+ Coffee 200',
              onTap: () => act(() => services.engine.quickAdd(200)),
            ),
            _QuickAction(
              icon: Icons.add,
              label: '+ Custom',
              onTap: () async {
                final ml = await askNumber(context, title: 'Add water', suffix: 'ml', max: 3000);
                if (ml != null) await act(() => services.engine.quickAdd(ml));
              },
            ),
            _QuickAction(icon: Icons.tune, label: 'Log level', onTap: () => showDayEndSheet(context, snap.logicalDay)),
          ],
        ),
        if (timeline.isNotEmpty) ...[
          const SectionLabel("Today's plan"),
          TileGroup(
            children: [
              for (final item in timeline)
                _TimelineRow(
                  item: item,
                  onTaken: item.supplementId == null
                      ? null
                      : () => act(() => services.engine.markSupplement(item.supplementId!, SupplementStatus.taken)),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Height reserved for the next-checkpoint pill beside the bottle.
const pillHeight = 64.0;

/// Where the pill sits: centred on its line, but below the level text and
/// never past the bottom of the bottle card.
double pillTop(double targetLevel, double bottleHeight) =>
    (BottleGauge.lineY(targetLevel, bottleHeight) - pillHeight / 2).clamp(96.0, bottleHeight - pillHeight);

/// The next checkpoint, pinned beside its line on the bottle.
class _NextPill extends StatelessWidget {
  const _NextPill({required this.at, required this.title});

  final String at;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: c.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.accent.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Next · $at',
            style: TextStyle(color: c.accent, fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: c.ink, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color: c.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: c.divider),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  Icon(icon, color: c.waterLine, size: 22),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: c.ink, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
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
    final done = item.state == TimelineState.done;
    final color = switch (item.state) {
      TimelineState.done => c.muted,
      TimelineState.next => c.ink,
      TimelineState.upcoming => c.ink.withValues(alpha: 0.8),
    };
    return Container(
      color: isNext ? c.accent.withValues(alpha: 0.08) : null,
      padding: EdgeInsets.fromLTRB(16, onTaken == null ? 14 : 4, 8, onTaken == null ? 14 : 4),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isNext ? c.accent : (done ? c.muted.withValues(alpha: 0.5) : Colors.transparent),
              border: isNext || done ? null : Border.all(color: c.muted, width: 1.5),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 52,
            child: Text(
              hhmm(item.at),
              style: TextStyle(color: isNext ? c.accent : c.muted, fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
          Expanded(
            child: Text(
              item.label,
              style: TextStyle(
                color: color,
                fontWeight: isNext ? FontWeight.w600 : FontWeight.w400,
                decoration: done ? TextDecoration.lineThrough : null,
                decorationColor: c.muted,
              ),
            ),
          ),
          if (done)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Icon(Icons.check, size: 18, color: c.muted),
            ),
          if (item.silent && !done)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Tooltip(
                message: 'No reminder: you are ahead, or past the daily limit',
                child: Icon(Icons.notifications_off_outlined, size: 16, color: c.muted),
              ),
            ),
          if (isNext)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                'next',
                style: TextStyle(color: c.accent, fontWeight: FontWeight.w600, fontSize: 12),
              ),
            ),
          if (onTaken != null) TextButton(onPressed: onTaken, child: const Text('Taken')),
        ],
      ),
    );
  }
}

/// Branded summary card: day, total against goal, a progress bar and pace.
/// Turns into a small celebration once the goal is reached.
class TodayHeader extends StatelessWidget {
  const TodayHeader({super.key, required this.snap});

  final TodaySnapshot snap;

  @override
  Widget build(BuildContext context) {
    final goal = snap.settings.goalMl;
    final progress = (snap.consumedMl / goal).clamp(0.0, 1.0);
    final reached = snap.consumedMl >= goal;
    const white70 = Color(0xB3FFFFFF);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Brand.navyTop, Brand.navyBottom],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(weekdayName(snap.logicalDay), style: const TextStyle(color: white70, fontSize: 13)),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${snap.consumedMl}',
                  style: Theme.of(
                    context,
                  ).textTheme.headlineMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                ),
                TextSpan(
                  text: '  of $goal ml',
                  style: const TextStyle(color: white70),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: progress),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 6,
                color: Brand.cyan,
                backgroundColor: const Color(0x33FFFFFF),
              ),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
            child: reached
                ? const Row(
                    key: ValueKey('reached'),
                    children: [
                      Icon(Icons.check_circle, color: Brand.cyan, size: 18),
                      SizedBox(width: 6),
                      Text(
                        "You hit today's goal",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                      ),
                    ],
                  )
                : Text(
                    paceText(snap.plan, goal),
                    key: const ValueKey('pace'),
                    style: const TextStyle(color: Brand.cyan, fontSize: 13),
                  ),
          ),
        ],
      ),
    );
  }
}

Future<void> _switchBottle(BuildContext context, TodaySnapshot snap) async {
  final services = AppScope.of(context);
  final picked = await showModalBottomSheet<Bottle>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ListTile(title: Text('Switch bottle'), subtitle: Text('The new bottle starts full.')),
          for (final b in snap.bottles)
            ListTile(
              leading: Icon(b.active ? Icons.check : Icons.water_drop_outlined),
              title: Text(b.name),
              trailing: Text('${b.ml} ml'),
              enabled: !b.active,
              onTap: () => Navigator.pop(sheet, b),
            ),
        ],
      ),
    ),
  );
  if (picked == null) return;
  await services.engine.switchBottle(picked.id);
  services.changed();
}
