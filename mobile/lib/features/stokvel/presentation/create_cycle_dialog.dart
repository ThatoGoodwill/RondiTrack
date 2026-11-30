import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/cents.dart';
import '../../../core/network/failure.dart';
import '../data/create_cycle_repository.dart';
import '../../home/presentation/providers.dart';

/// The API, not the phone, owns whether a new cycle may be opened.
Future<void> showCreateCycleDialog(
  BuildContext context, WidgetRef ref, String stokvelId) async {
  final label = TextEditingController();
  final amount = TextEditingController();
  final endsOn = TextEditingController();
  final today = DateTime.now().toUtc().add(const Duration(hours: 2));
  final defaultEnd = DateTime.utc(today.year, today.month + 2, 1)
    .subtract(const Duration(days: 1));
  label.text = '${today.year}-${today.month.toString().padLeft(2, '0')}';
  endsOn.text = '${defaultEnd.year}-${defaultEnd.month.toString().padLeft(2, '0')}'
    '-${defaultEnd.day.toString().padLeft(2, '0')}';
  Object? error;
  var busy = false;
  await showDialog<void>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (dialog, update) => AlertDialog(
        title: const Text('Open new cycle'),
        content: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: label, decoration:
            const InputDecoration(labelText: 'Cycle label')),
          TextField(controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Target amount (R)')),
          TextField(controller: endsOn, decoration:
            const InputDecoration(labelText: 'End date (YYYY-MM-DD)')),
          if (error case final issue?) Text(
            issue is Failure ? issue.message : issue.toString()),
        ])),
        actions: [
          TextButton(onPressed: busy ? null : () => Navigator.pop(dialog),
            child: const Text('Cancel')),
          FilledButton(onPressed: busy ? null : () async {
            final parsed = parseRands(amount.text);
            if (parsed is! ValidRands || label.text.trim().isEmpty ||
                !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(endsOn.text)) {
              update(() => error = const ValidationFailure(
                'Enter a label, a valid rand amount and a date.'));
              return;
            }
            update(() => busy = true);
            try {
              await ref.read(createCycleRepositoryProvider).create(
                stokvelId: stokvelId, label: label.text.trim(),
                amountCents: parsed.cents.value, endsOn: endsOn.text.trim());
              ref.invalidate(memberHomeProvider);
              // These are separate per-stokvel and all-home cache keys.
              // ignore: cascade_invocations
              ref.invalidate(stokvelDetailsProvider(stokvelId));
              if (dialog.mounted) Navigator.pop(dialog);
            } on Object catch (caught) {
              update(() => error = caught);
            } finally {
              if (dialog.mounted) update(() => busy = false);
            }
          }, child: Text(busy ? 'Opening…' : 'Open cycle')),
        ],
      ),
    ),
  );
  label.dispose(); amount.dispose(); endsOn.dispose();
}
