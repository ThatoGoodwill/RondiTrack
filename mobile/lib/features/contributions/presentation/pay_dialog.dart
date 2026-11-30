import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/cents.dart';
import '../../home/presentation/providers.dart';
import 'providers.dart';

/// A pending contribution is never described as paid before API confirmation.
Future<void> showPayDialog(BuildContext context, WidgetRef ref, {
  required String stokvelId,
  required String cycleId,
}) async {
  final input = TextEditingController();
  String? error;
  var submitting = false;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) => AlertDialog(
        title: const Text('Record a contribution'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: input,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount in rands', hintText: 'R 250,00'),
          ),
          if (error != null) Padding(
            padding: const EdgeInsets.only(top: 12), child: Text(error!)),
          const Text('A payment without signal remains pending until the API confirms it.'),
        ]),
        actions: [
          TextButton(onPressed: submitting ? null :
            () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: submitting ? null : () async {
            final parsed = parseRands(input.text);
            if (parsed is InvalidRands) {
              setState(() => error = parsed.reason);
              return;
            }
            if (parsed is! ValidRands) return;
            setState(() => submitting = true);
            try {
              final outbox = ref.read(contributionOutboxProvider);
              final key = await outbox.queue(
                stokvelId: stokvelId, cycleId: cycleId,
                amountCents: parsed.cents.value);
              await outbox.sendPending();
              final stillPending = await outbox.isPending(key);
              ref.invalidate(memberHomeProvider);
              // Each Riverpod provider is invalidated independently after payment.
              // ignore: cascade_invocations
              ref.invalidate(stokvelDetailsProvider(stokvelId));
              if (dialogContext.mounted && context.mounted) {
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(stillPending
                    ? 'Contribution saved locally, NOT yet recorded. Retry when online.'
                    : 'Contribution recorded successfully by the API.')));
              }
            } on Object catch (caught) {
              setState(() => error = caught.toString());
            } finally {
              if (dialogContext.mounted) setState(() => submitting = false);
            }
          }, child: Text(submitting ? 'Saving…' : 'Save payment')),
        ],
      ),
    ),
  );
  input.dispose();
}
