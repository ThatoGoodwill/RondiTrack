import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/session_manager.dart';
import '../../../core/network/failure.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _birth = TextEditingController();
  bool _register = false;
  bool _busy = false;
  Failure? _error;
  String? _success;
  DateTime? _rateLimitUntil;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _first.dispose();
    _last.dispose();
    _birth.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || (_rateLimitUntil?.isAfter(DateTime.now()) ?? false)) return;
    setState(() { _busy = true; _error = null; _success = null; });
    try {
      if (_register) {
        await ref.read(sessionManagerProvider).register({
          'firstName': _first.text.trim(),
          'lastName': _last.text.trim(),
          'email': _email.text.trim(),
          'dateOfBirth': _birth.text.trim(),
          'password': _password.text,
        });
        if (mounted) setState(() {
          _register = false;
          _success = 'Account created. Sign in with your details.';
        });
      } else {
        await ref.read(sessionManagerProvider)
            .signIn(_email.text.trim(), _password.text);
      }
    } on Object catch (error) {
      final failure = error is Failure ? error : const UnexpectedFailure();
      if (mounted) setState(() {
        _error = failure;
        if (failure case RateLimitedFailure(:final waitSeconds?)) {
          _rateLimitUntil = DateTime.now().add(Duration(seconds: waitSeconds));
          Future<void>.delayed(Duration(seconds: waitSeconds), () {
            if (mounted) setState(() => _rateLimitUntil = null);
          });
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String? _fieldError(String field) {
    final failure = _error;
    if (failure is! ValidationFailure) return null;
    for (final entry in failure.fields.entries) {
      if (entry.key.toLowerCase() == field.toLowerCase()) {
        return entry.value.join('. ');
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_register ? 'Create account' : 'Sign in to RondiTrack')),
    body: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: ListView(shrinkWrap: true,
        padding: const EdgeInsets.all(16),
        children: [
          if (_register) ...[
            TextField(controller: _first, enabled: !_busy,
              decoration: InputDecoration(labelText: 'First name',
                errorText: _fieldError('firstName'))),
            TextField(controller: _last, enabled: !_busy,
              decoration: InputDecoration(labelText: 'Last name',
                errorText: _fieldError('lastName'))),
            TextField(controller: _birth, readOnly: true,
              decoration: InputDecoration(labelText: 'Date of birth (YYYY-MM-DD)',
                errorText: _fieldError('dateOfBirth')),
              onTap: () async {
                final now = DateTime.now();
                final selected = await showDatePicker(
                  context: context, firstDate: DateTime(1900),
                  lastDate: now, initialDate: DateTime(now.year - 20));
                if (selected != null) {
                  _birth.text = '${selected.year.toString().padLeft(4, '0')}-'
                    '${selected.month.toString().padLeft(2, '0')}-'
                    '${selected.day.toString().padLeft(2, '0')}';
                }
              }),
          ],
          TextField(key: const Key('login-email'), controller: _email,
            enabled: !_busy, keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: InputDecoration(labelText: 'Email',
              errorText: _fieldError('email'))),
          TextField(key: const Key('login-password'), controller: _password,
            enabled: !_busy, obscureText: true,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(labelText: 'Password',
              errorText: _fieldError('password'))),
          if (_error case final failure?) ...[
            const SizedBox(height: 12),
            Text(failure is UnauthorisedFailure
              ? 'Email or password is incorrect.' : failure.message),
            if (failure.reference case final reference?)
              SelectableText('Reference: $reference'),
          ],
          if (_success case final success?) Text(success),
          const SizedBox(height: 12),
          FilledButton(key: const Key('login-submit'),
            onPressed: _busy || _rateLimitUntil != null ? null : _submit,
            child: Text(_busy ? 'Please wait...' :
              _register ? 'Register' : 'Sign in')),
          TextButton(onPressed: _busy ? null : () => setState(() {
            _register = !_register;
            _error = null;
          }), child: Text(_register
            ? 'Already registered? Sign in'
            : 'New to RondiTrack? Create account')),
        ],
      ),
    )),
  );
}
