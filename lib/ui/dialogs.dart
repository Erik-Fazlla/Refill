import 'package:flutter/material.dart';

/// Asks for a whole number between [min] and [max]; null if cancelled.
Future<int?> askNumber(
  BuildContext context, {
  required String title,
  required String suffix,
  int? initial,
  int min = 1,
  int max = 5000,
}) {
  final controller = TextEditingController(text: initial?.toString() ?? '');
  String? error;
  return showDialog<int>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (dialog, setState) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(suffixText: suffix, errorText: error),
          onChanged: (_) => setState(() => error = null),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value == null || value < min || value > max) {
                setState(() => error = 'Enter $min–$max');
                return;
              }
              Navigator.pop(dialog, value);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    ),
  );
}

Future<int?> pickMinuteOfDay(BuildContext context, int minuteOfDay) async {
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: minuteOfDay ~/ 60, minute: minuteOfDay % 60),
  );
  return picked == null ? null : picked.hour * 60 + picked.minute;
}
