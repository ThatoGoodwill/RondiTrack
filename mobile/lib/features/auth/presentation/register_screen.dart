import 'dart:async';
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
  bool rateBlocked = false;
  Timer? rateTimer;
  String? fieldError(String name) {
    final error = failure;
    if (error is ValidationFailure) {
      final messages = error.fields[name];
      return messages == null ? null : messages.join(', ');
    }
    return null;
  }
  Failure? failure;
  @override
  void dispose() {
    rateTimer?.cancel();
    first.dispose(); last.dispose(); email.dispose(); birth.dispose();
    password.dispose(); super.dispose();
  }
  Future<void> register() async {
    if (busy || rateBlocked) return;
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
      if (mounted) {
        final mapped = error is Failure ? error : const UnexpectedFailure();
        setState(() => failure = mapped);
        if (mapped is RateLimitedFailure && mapped.waitSeconds != null) {
          setState(() => rateBlocked = true);
          rateTimer?.cancel();
          rateTimer = Timer(Duration(seconds: mapped.waitSeconds!), () {
            if (mounted) setState(() => rateBlocked = false);
          });
        }
      }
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
          InputDecoration(labelText: 'First name', errorText: fieldError('firstName'))),
        TextField(controller: last, decoration:
          InputDecoration(labelText: 'Last name', errorText: fieldError('lastName'))),
        TextField(controller: email, keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(labelText: 'Email', errorText: fieldError('email'))),
        TextField(controller: birth,
          decoration: InputDecoration(labelText: 'Date of birth (YYYY-MM-DD)', errorText: fieldError('dateOfBirth'))),
        TextField(controller: password, obscureText: true,
          decoration: InputDecoration(labelText: 'Password (12+ characters)', errorText: fieldError('password'))),
        if (failure case final message?) ...[
          Text(message.message),
          if (message is ValidationFailure)
            for (final field in message.fields.entries)
              Text('${field.key}: ${field.value.join(', ')}'),
        ],
        FilledButton(onPressed: busy || rateBlocked ? null : register,
          child: Text(busy ? 'Creating account...' : 'Register')),
      ]))),
  );
}
