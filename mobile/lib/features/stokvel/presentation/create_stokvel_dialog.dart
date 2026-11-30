import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/cents.dart';
import '../../../core/network/failure.dart';
import 'create_stokvel_provider.dart';

class CreateStokvelDialog extends ConsumerStatefulWidget {
  const CreateStokvelDialog({super.key});
  @override
  ConsumerState<CreateStokvelDialog> createState() =>
      _CreateStokvelDialogState();
}

class _CreateStokvelDialogState extends ConsumerState<CreateStokvelDialog> {
  final name = TextEditingController();
  final amount = TextEditingController();
  final members = TextEditingController(text: '10');
  String frequency = 'Monthly';
  String? error;
  bool saving = false;

  @override
  void dispose() {
    name.dispose();
    amount.dispose();
    members.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (saving) return;
    final money = parseRands(amount.text);
    final count = int.tryParse(members.text);
    if (name.text.trim().isEmpty || money is InvalidRands ||
        count == null || count < 2 || count > 50) {
      setState(() => error =
          'Provide a name, valid rand amount and 2–50 members.');
      return;
    }
    setState(() { saving = true; error = null; });
    try {
      final id = await createStokvel(ref,
        name: name.text.trim(), contributionAmount: (money as ValidRands).cents,
        frequency: frequency, maxMembers: count);
      if (!mounted) return;
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      router.go('/stokvels/$id');
    } on Object catch (cause) {
      if (mounted) setState(() => error =
        cause is Failure ? cause.message : 'Could not create stokvel.');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Create stokvel'),
    content: SizedBox(width: 360, child: SingleChildScrollView(child:
      Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name,
          decoration: const InputDecoration(labelText: 'Stokvel name')),
        TextField(controller: amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Contribution in rands')),
        TextField(controller: members,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Maximum members')),
        DropdownButtonFormField<String>(
          initialValue: frequency,
          decoration: const InputDecoration(labelText: 'Frequency'),
          items: const ['Weekly','Fortnightly','Monthly']
            .map((value) => DropdownMenuItem(value: value,
              child: Text(value))).toList(),
          onChanged: saving ? null : (value) {
            if (value != null) setState(() => frequency = value);
          }),
        if (error != null) Text(error!),
      ]))),
    actions: [
      TextButton(onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel')),
      FilledButton(onPressed: saving ? null : submit,
        child: Text(saving ? 'Creating...' : 'Create')),
    ],
  );
}
