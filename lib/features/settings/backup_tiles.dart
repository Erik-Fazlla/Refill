import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/labels.dart';
import '../../data/backup.dart';

/// Settings → Backup: export everything to a file, or restore one.
class BackupTiles extends StatelessWidget {
  const BackupTiles({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppScope.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    void say(String text) => messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

    Future<void> export() async {
      final now = DateTime.now();
      final text = await services.repo.backup.export(now);
      final name = 'refill-backup-${now.year}-${_two(now.month)}-${_two(now.day)}.json';
      try {
        await services.platform.shareBackup(name, text);
      } catch (_) {
        say('Could not export the backup.');
      }
    }

    Future<void> import() async {
      final text = await services.platform.pickBackupFile();
      if (text == null || !context.mounted) return;
      final BackupData data;
      try {
        data = services.repo.backup.decode(text);
      } on BackupFormatException catch (e) {
        say(e.message);
        return;
      }
      final range = data.range;
      final what = range == null
          ? 'This backup has no water entries.'
          : 'This backup has ${data.intakeCount} water entries from '
                '${shortDate(range.$1)} to ${shortDate(range.$2)}.';
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Replace all data?'),
          content: Text('$what\n\nEverything currently in Refill will be replaced. This cannot be undone.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Replace')),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;
      try {
        await services.repo.backup.replaceAll(data);
      } on BackupFormatException catch (e) {
        say(e.message);
        return;
      }
      try {
        await services.engine.replan();
      } catch (_) {
        // Data is restored; reminders are rebuilt on the next app start.
      }
      services.changed();
      say('Backup restored');
    }

    return Column(
      children: [
        ListTile(
          title: const Text('Export backup'),
          subtitle: const Text('Save all your data as a file'),
          onTap: export,
        ),
        ListTile(
          title: const Text('Restore from backup'),
          subtitle: const Text('Replaces everything in Refill'),
          onTap: import,
        ),
      ],
    );
  }
}

String _two(int n) => n.toString().padLeft(2, '0');
