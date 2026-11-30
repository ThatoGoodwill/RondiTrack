import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/cents.dart';
import '../domain/payment_outcome.dart';
import 'payment_providers.dart';

class PayContributionDialog extends ConsumerStatefulWidget {
  const PayContributionDialog({required this.stokvelId,
    required this.cycleId, super.key});
  final String stokvelId;
  final String cycleId;

  @override
  ConsumerState<PayContributionDialog> createState() =>
      _PayContributionDialogState();
}

class _PayContributionDialogState extends ConsumerState<PayContributionDialog> {
  final amountController = TextEditingController();
  bool sending = false;
  String? message;

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  Future<void> pay() async {
    if (sending) return;
    final input = parseRands(amountController.text);
    if (input case InvalidRands(:final reason)) {
      setState(() => message = reason);
      return;
    }
    final cents = (input as ValidRands).cents;
    setState(() { sending = true; message = null; });
    try {
      final result = await submitPayment(ref,
        stokvelId: widget.stokvelId, cycleId: widget.cycleId,
        amount: cents);
      if (!mounted) return;
      if (result.outcome == PaymentOutcome.paid) {
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(
          const SnackBar(content: Text('Contribution recorded.')));
      } else {
        setState(() => message = result.message ??
          'Payment is pending. It has not been recorded yet.');
      }
    } on Object catch (error) {
      if (mounted) setState(() => message = error.toString());
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Record contribution'),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: amountController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(labelText: 'Amount in rands',
          hintText: 'R 150,50'),
        enabled: !sending),
      if (message != null) Padding(padding: const EdgeInsets.only(top: 12),
        child: Text(message!)),
    ]),
    actions: [
      TextButton(onPressed: sending ? null : () => Navigator.of(context).pop(),
        child: const Text('Cancel')),
      FilledButton(onPressed: sending ? null : pay,
        child: Text(sending ? 'Saving...' : 'Pay')),
    ],
  );
}
