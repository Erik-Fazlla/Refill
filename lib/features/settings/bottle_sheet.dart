import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/models.dart';

/// Add or edit a bottle: name, size, make it the one in use, or delete it.
Future<void> editBottle(BuildContext context, Bottle? existing, {required bool canDelete}) {
  final services = AppScope.of(context);
  final name = TextEditingController(text: existing?.name ?? '');
  final size = TextEditingController(text: existing?.ml.toString() ?? '');
  String? nameError;
  String? sizeError;
  var busy = false;

  Future<void> close(BuildContext sheet) async {
    Navigator.pop(sheet);
    await services.engine.replan();
    services.changed();
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setState) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.of(sheet).viewInsets.bottom + MediaQuery.of(sheet).viewPadding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('bottleName'),
              controller: name,
              decoration: InputDecoration(labelText: 'Name', hintText: 'Work bottle', errorText: nameError),
              onChanged: (_) => setState(() => nameError = null),
            ),
            TextField(
              key: const Key('bottleSize'),
              controller: size,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Size',
                suffixText: 'ml',
                errorText: sizeError,
                helperText: existing?.active == false ? 'Use now starts this bottle full' : null,
              ),
              onChanged: (_) => setState(() => sizeError = null),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (canDelete && existing != null)
                  TextButton(
                    onPressed: () async {
                      final deleted = await services.repo.deleteBottle(existing.id);
                      if (!deleted) {
                        setState(() => nameError = 'The bottle in use cannot be deleted');
                        return;
                      }
                      if (sheet.mounted) await close(sheet);
                    },
                    child: const Text('Delete'),
                  ),
                if (existing != null && !existing.active)
                  TextButton(
                    onPressed: () async {
                      await services.engine.switchBottle(existing.id);
                      if (sheet.mounted) await close(sheet);
                    },
                    child: const Text('Use now'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () async {
                          final ml = int.tryParse(size.text.trim());
                          setState(() {
                            nameError = name.text.trim().isEmpty ? 'Enter a name' : null;
                            sizeError = ml == null || ml < 100 || ml > 3000 ? 'Enter 100–3000' : null;
                          });
                          if (nameError != null || sizeError != null) return;
                          setState(() => busy = true);
                          if (existing == null) {
                            await services.repo.addBottle(name: name.text.trim(), ml: ml!);
                          } else {
                            await services.repo.updateBottle(id: existing.id, name: name.text.trim(), ml: ml!);
                          }
                          if (sheet.mounted) await close(sheet);
                        },
                  child: const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  ); // Controllers are left to GC: the sheet still animates out after pop.
}
