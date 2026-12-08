import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/labels.dart';
import '../../core/models.dart';
import '../../ui/dialogs.dart';
import '../../ui/loader.dart';
import '../../ui/theme.dart';

class SupplementsScreen extends StatelessWidget {
  const SupplementsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        floatingActionButton: FloatingActionButton(
          tooltip: 'Add supplement',
          onPressed: () => editSupplement(context, null),
          child: const Icon(Icons.add),
        ),
        body: Loader<List<SupplementSpec>>(
          load: (s) => s.repo.activeSupplements(),
          builder: (context, list) => list.isEmpty
              ? Center(
                  child: Text('Add the pills or supplements you take.', style: TextStyle(color: context.colors.muted)))
              : ListView(children: [
                  for (final sup in list)
                    ListTile(
                      title: Text(sup.name),
                      subtitle: Text('${sup.dose} · ${minuteLabel(sup.minuteOfDay)} · ${weekdaysLabel(sup.weekdays)}'),
                      onTap: () => editSupplement(context, sup),
                    ),
                ]),
        ),
      );
}

const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

Future<void> editSupplement(BuildContext context, SupplementSpec? existing) {
  final services = AppScope.of(context);
  final name = TextEditingController(text: existing?.name ?? '');
  final dose = TextEditingController(text: existing?.dose ?? '');
  var minute = existing?.minuteOfDay ?? 540;
  final days = {...(existing?.weekdays ?? const {1, 2, 3, 4, 5, 6, 7})};
  String? error;

  Future<void> done(BuildContext sheet) async {
    Navigator.pop(sheet);
    await services.engine.replan();
    services.changed();
  }

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setState) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.of(sheet).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(
            key: const Key('name'),
            controller: name,
            decoration: InputDecoration(labelText: 'Name', hintText: 'Vitamin D', errorText: error),
            onChanged: (_) => setState(() => error = null),
          ),
          TextField(
            key: const Key('dose'),
            controller: dose,
            decoration: const InputDecoration(labelText: 'Dose', hintText: '1000 IU'),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Time'),
            trailing: Text(minuteLabel(minute)),
            onTap: () async {
              final m = await pickMinuteOfDay(sheet, minute);
              if (m != null) setState(() => minute = m);
            },
          ),
          Wrap(spacing: 4, children: [
            for (var d = 1; d <= 7; d++)
              FilterChip(
                label: Text(_dayLetters[d - 1]),
                selected: days.contains(d),
                onSelected: (on) => setState(() => on ? days.add(d) : days.remove(d)),
              ),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            if (existing != null)
              TextButton(
                onPressed: () async {
                  await services.repo.setSupplementActive(existing.id, active: false);
                  if (sheet.mounted) await done(sheet);
                },
                child: const Text('Remove'),
              ),
            const Spacer(),
            FilledButton(
              onPressed: () async {
                if (name.text.trim().isEmpty) {
                  setState(() => error = 'Enter a name');
                  return;
                }
                final weekdays = days.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : days;
                if (existing == null) {
                  await services.repo.addSupplement(
                      name: name.text.trim(), dose: dose.text.trim(), minuteOfDay: minute, weekdays: weekdays);
                } else {
                  await services.repo.updateSupplement(
                      id: existing.id, name: name.text.trim(), dose: dose.text.trim(), minuteOfDay: minute, weekdays: weekdays);
                }
                if (sheet.mounted) await done(sheet);
              },
              child: const Text('Save'),
            ),
          ]),
        ]),
      ),
    ),
  );
}
