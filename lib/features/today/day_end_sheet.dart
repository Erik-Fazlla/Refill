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
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('How full is your bottle now?', style: Theme.of(sheet).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('The bottle you are drinking from right now.', style: TextStyle(color: sheet.colors.muted)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (label, level) in dayEndLevels)
                  ActionChip(
                    label: Text(label),
                    onPressed: () async {
                      Navigator.pop(sheet);
                      await services.engine.dayEndLevel(level, logicalDay: logicalDay);
                      services.changed();
                    },
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
