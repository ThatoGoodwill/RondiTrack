import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/network/client.dart';
import '../../../core/network/failure.dart';
import '../../../core/network/failure_mapper.dart';

/// The route is created once after sign-in; never POST again on widget rebuild.
class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({required this.code, super.key});
  final String code;
  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  bool _joining = false;
  bool _joined = false;
  Failure? _failure;

  @override
  void initState() {
    super.initState();
    unawaited(Future<void>.microtask(_joinOnce));
  }

  Future<void> _joinOnce() async {
    if (_joining || _joined) return;
    if (!mounted) return;
    setState(() => _joining = true);
    try {
      final response = await ref.read(dioProvider).post<dynamic>(
        '/api/v1/invites/${Uri.encodeComponent(widget.code)}/join');
      final body = Map<String, dynamic>.from(response.data as Map);
      _joined = true;
      final id = body['stokvelId'] as String;
      if (mounted) context.go('/stokvels/$id');
    } on Object catch (error) {
      if (mounted) setState(() => _failure = mapFailure(error));
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Stokvel invitation')),
    body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('Stokvel invitation'),
      Text('Invite code: ${widget.code}'),
      if (_joining) const CircularProgressIndicator(),
      if (_failure case final failure?) ...[
        Text(failure is NotFoundFailure
          ? 'This invitation is invalid or has expired.' : failure.message),
        if (failure.canRetry) TextButton(
          onPressed: _joinOnce, child: const Text('Try again')),
      ],
    ])),
  );
}
