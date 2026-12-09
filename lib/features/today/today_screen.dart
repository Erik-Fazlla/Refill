import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
      HapticFeedback.lightImpact();
      await write();
      services.changed();
    }

    Widget chip(String label, VoidCallback onTap) => ActionChip(
          label: Text(label, style: TextStyle(color: c.onChip)),
          backgroundColor: c.chip,
          side: BorderSide(color: c.waterLine.withValues(alpha: 0.5)),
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
      TodayHeader(snap: snap),
      if (snap.bottles.length > 1)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('bottleSwitch'),
            onPressed: () => _switchBottle(context, snap),
            icon: const Icon(Icons.swap_horiz, size: 18),
            label: Text(snap.activeBottle?.name ?? 'Bottle'),
          ),
        ),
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
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(weekdayName(snap.logicalDay), style: const TextStyle(color: white70, fontSize: 13)),
        const SizedBox(height: 4),
        Text.rich(TextSpan(children: [
          TextSpan(
            text: '${snap.consumedMl}',
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
          ),
          TextSpan(text: '  of $goal ml', style: const TextStyle(color: white70)),
        ])),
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
              ? const Row(key: ValueKey('reached'), children: [
                  Icon(Icons.check_circle, color: Brand.cyan, size: 18),
                  SizedBox(width: 6),
                  Text("You hit today's goal", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
                ])
              : Text(paceText(snap.plan, goal),
                  key: const ValueKey('pace'), style: const TextStyle(color: Brand.cyan, fontSize: 13)),
        ),
      ]),
    );
  }
}

Future<void> _switchBottle(BuildContext context, TodaySnapshot snap) async {
  final services = AppScope.of(context);
  final picked = await showModalBottomSheet<Bottle>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const ListTile(title: Text('Switch bottle'), subtitle: Text('The new bottle starts full.')),
        for (final b in snap.bottles)
          ListTile(
            leading: Icon(b.active ? Icons.check : Icons.water_drop_outlined),
            title: Text(b.name),
            trailing: Text('${b.ml} ml'),
            enabled: !b.active,
            onTap: () => Navigator.pop(sheet, b),
          ),
      ]),
    ),
  );
  if (picked == null) return;
  await services.engine.switchBottle(picked.id);
  services.changed();
}
