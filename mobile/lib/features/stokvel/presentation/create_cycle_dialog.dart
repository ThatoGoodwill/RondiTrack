import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/cents.dart';
import '../../../core/network/failure.dart';
import 'create_cycle_provider.dart';

class CreateCycleDialog extends ConsumerStatefulWidget {
  const CreateCycleDialog({required this.stokvelId, super.key});
  final String stokvelId;
  @override
  ConsumerState<CreateCycleDialog> createState() => _CreateCycleDialogState();
}

class _CreateCycleDialogState extends ConsumerState<CreateCycleDialog> {
  final label = TextEditingController();
  final amount = TextEditingController();
  DateTime? end;
  String? error;
  bool saving = false;

  @override
  void dispose() {
    label.dispose();
    amount.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (saving) return;
    final parsed = parseRands(amount.text);
    if (label.text.trim().isEmpty || parsed is InvalidRands) {
      setState(() => error = 'Provide a cycle name and a valid rand amount.');
      return;
    }
    setState(() { saving = true; error = null; });
    try {
      String? endsOn;
      if (end != null) {
        endsOn = '${end!.year.toString().padLeft(4, '0')}-'
          '${end!.month.toString().padLeft(2, '0')}-'
          '${end!.day.toString().padLeft(2, '0')}';
      }
      await createCycle(ref, stokvelId: widget.stokvelId,
        label: label.text.trim(), target: (parsed as ValidRands).cents,
        endsOn: endsOn);
      if (mounted) Navigator.pop(context);
    } on Object catch (cause) {
      if (mounted) setState(() => error =
        cause is Failure ? cause.message : 'Could not open cycle.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Open contribution cycle'),
    content: SizedBox(width: 340, child: SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: label,
          decoration: const InputDecoration(labelText: 'Cycle label',
            hintText: '2026-11')),
        TextField(controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Target in rands')),
        OutlinedButton(onPressed: () async {
          final selected = await showDatePicker(context: context,
            initialDate: end ?? DateTime.now(),
            firstDate: DateTime.now(), lastDate: DateTime(2035));
          if (selected != null) setState(() => end = selected);
        }, child: Text(end == null ? 'Optional end date' :
          '${end!.year}-${end!.month}-${end!.day}')),
        if (error != null) Text(error!),
      ]),
    )),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : submit,
        child: Text(saving ? 'Opening...' : 'Open cycle')),
    ],
  );
}
