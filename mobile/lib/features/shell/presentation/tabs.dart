import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/auth/session_manager.dart';
import '../../../core/widgets/failure_message.dart';
import '../../offline/data/payment_outbox.dart';
import '../../home/presentation/providers.dart';

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activity = ref.watch(activityFeedProvider);
    return Scaffold(appBar: AppBar(title: const Text('Activity')),
      body: activity.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => FailureMessage(error: error,
          retry: () => ref.invalidate(activityFeedProvider)),
        data: (items) => items.isEmpty
          ? const Center(child: Text('No activity yet. Join a stokvel to get started.'))
          : ListView(children: [for (final item in items)
            ListTile(title: Text(item))])));
  }
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final persona = ref.watch(fakeAuthProvider);
    return Scaffold(appBar: AppBar(title: const Text('Profile')),
      body: ListView(children: [
        ListTile(title: const Text('Signed in as'),
          subtitle: Text(persona ?? 'Signed out')),
        ListTile(title: const Text('Sign out'),
          leading: const Icon(Icons.logout),
          onTap: () async {
            final owner = ref.read(currentUserIdProvider);
            final pending = owner == null ? <Object>[] :
                await ref.read(paymentOutboxProvider).db.pendingFor(owner);
            if (pending.isNotEmpty && context.mounted) {
              final confirmed = await showDialog<bool>(context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Pending contribution'),
                  content: const Text('A contribution has not reached the server. '
                    'Signing out removes it from this phone. Continue?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Keep signed in')),
                    FilledButton(onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Sign out')),
                  ]));
              if (confirmed != true) return;
            }
            await ref.read(sessionManagerProvider).signOut();
          }),
      ]));
  }
}
