import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/failure.dart';
import '../../../core/routing/routes.dart';
import '../../home/presentation/providers.dart';
import 'providers.dart';
import '../data/invite_repository.dart';

class InviteScreen extends ConsumerStatefulWidget {
  const InviteScreen({required this.code, super.key});
  final String code;

  @override
  ConsumerState<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends ConsumerState<InviteScreen> {
  bool _joining = false;
  Failure? _error;

  Future<void> _join() async {
    if (_joining) return;
    setState(() { _joining = true; _error = null; });
    try {
      final stokvelId = await ref.read(inviteRepositoryProvider).join(widget.code);
      ref.invalidate(memberHomeProvider);
      if (mounted) StokvelDestination(stokvelId).go(context);
    } on Object catch (error) {
      if (mounted) setState(() => _error =
          error is Failure ? error : const UnexpectedFailure());
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = ref.watch(invitePreviewProvider(widget.code));
    return Scaffold(appBar: AppBar(title: const Text('Invitation')),
      body: preview.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(
          error is NotFoundFailure
            ? 'This invite is invalid or expired. Ask for a new one.'
            : error is Failure ? error.message : 'Could not load invitation')),
        data: (invite) => Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(shrinkWrap: true, children: [
            ListTile(title: Text(invite.name), subtitle: Text(invite.rules)),
            ListTile(title: const Text('Members'),
              subtitle: Text('${invite.memberCount} / ${invite.maxMembers}')),
            if (_error case final failure?) Text(failure.message),
            FilledButton(onPressed: _joining ? null : _join,
              child: Text(_joining ? 'Joining...' : 'Join stokvel')),
          ]),
        )),
      ),
    );
  }
}
