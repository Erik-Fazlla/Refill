import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/labels.dart';
import '../../core/models.dart';
import '../../core/supplement_rules.dart';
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.medication_outlined, size: 48, color: context.colors.waterLine),
                  const SizedBox(height: 12),
                  Text('Add the pills or supplements you take.', style: TextStyle(color: context.colors.muted)),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
              children: [
                const SectionLabel('Your supplements'),
                TileGroup(
                  children: [
                    for (final sup in list)
                      ListTile(
                        contentPadding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                        leading: CircleAvatar(
                          backgroundColor: context.colors.chip,
                          foregroundColor: context.colors.waterLine,
                          child: const Icon(Icons.medication_outlined, size: 20),
                        ),
                        title: Text(sup.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                        subtitle: Text(
                          [
                            if (sup.dose.isNotEmpty) sup.dose,
                            minuteLabel(sup.minuteOfDay),
                            weekdaysLabel(sup.weekdays),
                            ?timingLabel(sup.timing),
                          ].join(' · '),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (spacingConflict(sup, list) case final c?)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Tooltip(
                                  message: 'Less than ${c.hours} h from ${c.other.name}',
                                  child: Icon(
                                    Icons.warning_amber_rounded,
                                    key: Key('conflict${sup.id}'),
                                    color: Colors.orange,
                                  ),
                                ),
                              ),
                            if (sup.stock != null) _StockBadge(left: sup.stock!, low: sup.lowStock),
                          ],
                        ),
                        onTap: () => editSupplement(context, sup),
                      ),
                  ],
                ),
              ],
            ),
    ),
  );
}

class _StockBadge extends StatelessWidget {
  const _StockBadge({required this.left, required this.low});

  final int left;
  final bool low;

  @override
  Widget build(BuildContext context) {
    final color = low ? Theme.of(context).colorScheme.error : context.colors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: low ? 0.15 : 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$left left',
        style: TextStyle(color: color, fontSize: 12, fontWeight: low ? FontWeight.w600 : FontWeight.w500),
      ),
    );
  }
}

const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

Future<void> editSupplement(BuildContext context, SupplementSpec? existing) async {
  final services = AppScope.of(context);
  final others = [
    for (final o in await services.repo.activeSupplements())
      if (o.id != existing?.id) o,
  ];
  if (!context.mounted) return;
  var timing = existing?.timing ?? SupplementTiming.any;
  var apartFrom = others.any((o) => o.id == existing?.apartFrom) ? existing?.apartFrom : null;
  var apartHours = existing?.apartHours ?? 2;
  final name = TextEditingController(text: existing?.name ?? '');
  final dose = TextEditingController(text: existing?.dose ?? '');
  var minute = existing?.minuteOfDay ?? 540;
  final days = {
    ...(existing?.weekdays ?? const {1, 2, 3, 4, 5, 6, 7}),
  };
  final initialStock = existing?.stock?.toString() ?? '';
  final stock = TextEditingController(text: initialStock);
  String? stockError;
  final warnAt = TextEditingController(text: '${existing?.warnAt ?? 7}');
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
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.of(sheet).viewInsets.bottom + MediaQuery.of(sheet).viewPadding.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
              Wrap(
                spacing: 4,
                children: [
                  for (var d = 1; d <= 7; d++)
                    FilterChip(
                      label: Text(_dayLetters[d - 1]),
                      selected: days.contains(d),
                      onSelected: (on) => setState(() => on ? days.add(d) : days.remove(d)),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SegmentedButton<SupplementTiming>(
                key: const Key('timing'),
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: SupplementTiming.any, label: Text('Any time')),
                  ButtonSegment(value: SupplementTiming.withFood, label: Text('With food')),
                  ButtonSegment(value: SupplementTiming.emptyStomach, label: Text('Empty stomach')),
                ],
                selected: {timing},
                onSelectionChanged: (v) => setState(() => timing = v.first),
              ),
              if (others.isNotEmpty)
                Row(
                  children: [
                    const Expanded(child: Text('Keep apart from')),
                    DropdownButton<int?>(
                      key: const Key('apartFrom'),
                      value: apartFrom,
                      underline: const SizedBox.shrink(),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('Nothing')),
                        for (final o in others) DropdownMenuItem<int?>(value: o.id, child: Text(o.name)),
                      ],
                      onChanged: (v) => setState(() => apartFrom = v),
                    ),
                    if (apartFrom != null) ...[
                      const SizedBox(width: 8),
                      DropdownButton<int>(
                        key: const Key('apartHours'),
                        value: apartHours,
                        underline: const SizedBox.shrink(),
                        items: [for (var h = 1; h <= 6; h++) DropdownMenuItem(value: h, child: Text('$h h'))],
                        onChanged: (v) => setState(() => apartHours = v ?? apartHours),
                      ),
                    ],
                  ],
                ),
              if (spacingConflict(
                    SupplementSpec(
                      id: existing?.id ?? -1,
                      name: name.text,
                      dose: dose.text,
                      minuteOfDay: minute,
                      weekdays: days.isEmpty ? const {1, 2, 3, 4, 5, 6, 7} : days,
                      apartFrom: apartFrom,
                      apartHours: apartHours,
                    ),
                    others,
                  )
                  case final c?)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 18),
                      const SizedBox(width: 6),
                      Expanded(child: Text('Less than ${c.hours} h from ${c.other.name}')),
                      if (c.suggestedMinute case final m?)
                        TextButton(
                          key: const Key('moveTime'),
                          onPressed: () => setState(() => minute = m),
                          child: Text('Move to ${minuteLabel(m)}'),
                        ),
                    ],
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('stock'),
                      controller: stock,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Pills left',
                        hintText: 'Leave empty to not track',
                        errorText: stockError,
                      ),
                      onChanged: (_) => setState(() => stockError = null),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 88,
                    child: TextField(
                      key: const Key('warnAt'),
                      controller: warnAt,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Warn at'),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final pack = await askNumber(sheet, title: 'Pills in the new pack', suffix: 'pills', initial: 30);
                      if (pack != null) setState(() => stock.text = '${(int.tryParse(stock.text) ?? 0) + pack}');
                    },
                    child: const Text('+ New pack'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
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
                      final stockText = stock.text.trim();
                      final left = int.tryParse(stockText);
                      if (stockText.isNotEmpty && (left == null || left < 0)) {
                        setState(() => stockError = 'Enter a number, or leave empty');
                        return;
                      }
                      final warn = int.tryParse(warnAt.text.trim()) ?? 7;
                      if (existing == null) {
                        await services.repo.addSupplement(
                          name: name.text.trim(),
                          dose: dose.text.trim(),
                          minuteOfDay: minute,
                          weekdays: weekdays,
                          stock: left,
                          warnAt: warn < 0 ? 0 : warn,
                          timing: timing,
                          apartFrom: apartFrom,
                          apartHours: apartHours,
                        );
                      } else {
                        // Only write the stock when the user changed it, so a sheet
                        // left open does not undo doses taken meanwhile.
                        final current = stockText == initialStock
                            ? (await services.repo.supplementById(existing.id))?.stock
                            : left;
                        await services.repo.updateSupplement(
                          id: existing.id,
                          name: name.text.trim(),
                          dose: dose.text.trim(),
                          minuteOfDay: minute,
                          weekdays: weekdays,
                          stock: current,
                          warnAt: warn < 0 ? 0 : warn,
                          timing: timing,
                          apartFrom: apartFrom,
                          apartHours: apartHours,
                        );
                      }
                      if (sheet.mounted) await done(sheet);
                    },
                    child: const Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
