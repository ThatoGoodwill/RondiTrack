import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/cents.dart';
import '../../../core/network/failure.dart';
import '../../home/presentation/providers.dart';
import '../data/create_stokvel_repository.dart';

Future<void> showCreateStokvelDialog(
  BuildContext context, WidgetRef ref) async {
  final name = TextEditingController();
  final amount = TextEditingController();
  final maxMembers = TextEditingController(text: '10');
  var frequency = 'Monthly';
  Object? error;
  var busy = false;
  await showDialog<void>(
    context: context,
    builder: (dialog) => StatefulBuilder(builder: (dialog, update) =>
      AlertDialog(title: const Text('Create stokvel'),
        content: SingleChildScrollView(child: Column(mainAxisSize:
          MainAxisSize.min, children: [
          TextField(controller: name, decoration:
            const InputDecoration(labelText: 'Stokvel name')),
          TextField(controller: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Contribution (R)')),
          DropdownButtonFormField<String>(
            initialValue: frequency,
            decoration: const InputDecoration(labelText: 'Frequency'),
            items: ['Weekly', 'Fortnightly', 'Monthly'].map((label) =>
              DropdownMenuItem(value: label, child: Text(label))).toList(),
            onChanged: (value) {
              if (value != null) update(() => frequency = value);
            }),
          TextField(controller: maxMembers, keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Maximum members (2–50)')),
          if (error case final failure?) Text(failure is Failure
            ? failure.message : failure.toString()),
        ])),
        actions: [
          TextButton(onPressed: busy ? null : () => Navigator.pop(dialog),
            child: const Text('Cancel')),
          FilledButton(onPressed: busy ? null : () async {
            final money = parseRands(amount.text);
            final maximum = int.tryParse(maxMembers.text);
            if (money is! ValidRands || maximum == null ||
                maximum < 2 || maximum > 50 || name.text.trim().isEmpty) {
              update(() => error = const ValidationFailure(
                'Enter a name, valid rands and 2–50 members.'));
              return;
            }
            update(() => busy = true);
            try {
              await ref.read(createStokvelRepositoryProvider).create(
                name: name.text.trim(), amountCents: money.cents.value,
                frequency: frequency, maxMembers: maximum);
              ref.invalidate(memberHomeProvider);
              if (dialog.mounted) Navigator.pop(dialog);
            } on Object catch (e) {
              update(() => error = e);
            } finally {
              if (dialog.mounted) update(() => busy = false);
            }
          }, child: Text(busy ? 'Creating…' : 'Create')),
        ],
      )));
  name.dispose(); amount.dispose(); maxMembers.dispose();
}
