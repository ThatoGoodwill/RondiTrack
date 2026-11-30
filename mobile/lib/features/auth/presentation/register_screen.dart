import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/failure.dart';
import '../../../core/auth/session_service.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}
class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final first = TextEditingController();
  final last = TextEditingController();
  final email = TextEditingController();
  final birth = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  Failure? failure;
  @override
  void dispose() {
    first.dispose(); last.dispose(); email.dispose(); birth.dispose();
    password.dispose(); super.dispose();
  }
  Future<void> register() async {
    if (busy) return;
    setState(() { busy = true; failure = null; });
    try {
      await ref.read(sessionServiceProvider).register(
        firstName: first.text.trim(), lastName: last.text.trim(),
        email: email.text.trim(), dateOfBirth: birth.text.trim(),
        password: password.text);
      if (mounted) {
        final from = GoRouterState.of(context).uri.queryParameters['from'];
        context.go(from == null ? '/sign-in' : '/sign-in?from=${Uri.encodeComponent(from)}');
      }
    } on Object catch (error) {
      if (mounted) setState(() => failure = error is Failure
        ? error : const UnexpectedFailure());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Create account')),
    body: Center(child: ConstrainedBox(constraints:
      const BoxConstraints(maxWidth: 420),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(controller: first, decoration:
          const InputDecoration(labelText: 'First name')),
        TextField(controller: last, decoration:
          const InputDecoration(labelText: 'Last name')),
        TextField(controller: email, keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'Email')),
        TextField(controller: birth,
          decoration: const InputDecoration(labelText: 'Date of birth (YYYY-MM-DD)')),
        TextField(controller: password, obscureText: true,
          decoration: const InputDecoration(labelText: 'Password (12+ characters)')),
        if (failure case final message?) ...[
          Text(message.message),
          if (message is ValidationFailure)
            for (final field in message.fields.entries)
              Text('${field.key}: ${field.value.join(', ')}'),
        ],
        FilledButton(onPressed: busy ? null : register,
          child: Text(busy ? 'Creating account...' : 'Register')),
      ]))),
  );
}
