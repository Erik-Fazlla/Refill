import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/day_window.dart';
import '../../core/labels.dart';
import '../../core/models.dart';
import '../../ui/dialogs.dart';
import '../../ui/loader.dart';
import '../../ui/theme.dart';
import '../marks/marks_screen.dart';
import 'backup_tiles.dart';
import 'bottle_sheet.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Loader<(RefillSettings?, List<Bottle>)>(
    load: (s) async => (await s.repo.loadSettings(), await s.repo.bottles()),
    builder: (context, data) =>
        data.$1 == null ? const SizedBox.shrink() : _SettingsView(settings: data.$1!, bottles: data.$2),
  );
}

class _SettingsView extends StatelessWidget {
  const _SettingsView({required this.settings, required this.bottles});

  final RefillSettings settings;
  final List<Bottle> bottles;

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final s = settings;

    Future<void> save(RefillSettings next) async {
      await services.repo.saveSettings(next);
      await services.engine.replan();
      services.changed();
    }

    final now = DateTime.now();
    final paused = s.quietUntil != null && now.isBefore(s.quietUntil!);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        const SectionLabel('Water'),
        TileGroup(
          children: [
            ListTile(
              title: const Text('Daily goal'),
              trailing: Text('${s.goalMl} ml'),
              onTap: () async {
                final v = await askNumber(
                  context,
                  title: 'Daily goal',
                  suffix: 'ml',
                  initial: s.goalMl,
                  min: 500,
                  max: 6000,
                );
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
          ],
        ),
        const SectionLabel('Schedule'),
        TileGroup(
          children: [
            SwitchListTile(
              title: const Text('Reminders'),
              value: s.remindersEnabled,
              onChanged: (on) => save(s.copyWith(remindersEnabled: on)),
            ),
            SwitchListTile(
              key: const Key('onlyWhenBehind'),
              title: const Text('Only when behind'),
              subtitle: const Text('Skip reminders while you are ahead of pace'),
              value: s.onlyWhenBehind,
              onChanged: (on) => save(s.copyWith(onlyWhenBehind: on)),
            ),
            ListTile(
              title: const Text('Most reminders a day'),
              trailing: DropdownButton<int>(
                key: const Key('reminderBudget'),
                value: s.reminderBudget ?? 0,
                underline: const SizedBox.shrink(),
                items: [
                  for (final n in const [0, 4, 6, 8, 10])
                    DropdownMenuItem(value: n, child: Text(n == 0 ? 'No limit' : '$n')),
                ],
                onChanged: (n) =>
                    save(n == null || n == 0 ? s.copyWith(clearBudget: true) : s.copyWith(reminderBudget: n)),
              ),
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
                save(
                  s.copyWith(
                    quietUntil: DayWindow(
                      logicalDay: tomorrow,
                      wakeMinute: s.wakeMinute,
                      sleepMinute: s.sleepMinute,
                    ).reminderStart,
                  ),
                );
              },
            ),
          ],
        ),
        const SectionLabel('Bottles'),
        TileGroup(
          children: [
            for (final b in bottles)
              ListTile(
                leading: Icon(b.active ? Icons.water_drop : Icons.water_drop_outlined, color: context.colors.waterLine),
                title: Text(b.name),
                subtitle: b.active ? const Text('In use') : null,
                trailing: Text('${b.ml} ml'),
                onTap: () => editBottle(context, b, canDelete: !b.active && bottles.length > 1),
              ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Add bottle'),
              onTap: () => editBottle(context, null, canDelete: false),
            ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Time marks'),
              subtitle: const Text('When to be down to each line; print them for your bottle'),
              onTap: () => openTimeMarks(context),
            ),
          ],
        ),
        const SectionLabel('Reliability'),
        const TileGroup(children: [_ReliabilityTiles()]),
        const SectionLabel('Health'),
        TileGroup(
          children: [
            SwitchListTile(
              key: const Key('healthSync'),
              title: const Text('Save to Health Connect'),
              subtitle: const Text('Adds what you drink from today on. Corrections stay in Refill.'),
              value: s.healthSync,
              onChanged: (on) async {
                if (!on) return save(s.copyWith(healthSync: false));
                final messenger = ScaffoldMessenger.of(context);
                final granted = await services.platform.enableHealth();
                if (granted != true) {
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        granted == null
                            ? 'Health Connect is not available on this phone.'
                            : 'Refill needs permission to add water in Health Connect.',
                      ),
                    ),
                  );
                  return;
                }
                final day = logicalDayFor(DateTime.now(), s.wakeMinute);
                final dayStart = day.add(Duration(minutes: s.wakeMinute));
                await services.repo.setHealthSyncedId(await services.repo.maxIntakeIdBefore(dayStart));
                // Settings may have changed while the permission dialog was open.
                final latest = await services.repo.loadSettings() ?? s;
                await save(latest.copyWith(healthSync: true));
              },
            ),
          ],
        ),
        const SectionLabel('Backup'),
        const TileGroup(children: [BackupTiles()]),
      ],
    );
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
        return Column(
          children: [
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
          ],
        );
      },
    );
  }
}
