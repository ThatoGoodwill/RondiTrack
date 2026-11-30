import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/auth/session_service.dart';
import '../../../core/widgets/failure_message.dart';
import '../../contributions/presentation/providers.dart';
import '../../profile/presentation/providers.dart';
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
    final profile = ref.watch(memberProfileProvider);
    return Scaffold(appBar: AppBar(title: const Text('Profile')),
      body: ListView(children: [
        ListTile(title: const Text('Signed in as'),
          subtitle: profile.when(
            data: (member) => Text('${member.name} • ${member.email}'),
            loading: () => const Text('Loading account…'),
            error: (_, _) => Text(persona == null
              ? 'Signed out' : 'Account details unavailable'),
          )),
        ListTile(title: const Text('Sign out'),
          leading: const Icon(Icons.logout),
          onTap: () async {
            final pending = await ref.read(contributionOutboxProvider)
              .pendingCount();
            if (!context.mounted) return;
            if (pending > 0) {
              final confirmed = await showDialog<bool>(
                context: context, builder: (dialog) => AlertDialog(
                  title: const Text('Pending payment'),
                  content: Text('$pending payment(s) have not been confirmed. '
                    'Signing out will discard them.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(dialog, false),
                      child: const Text('Keep working')),
                    FilledButton(onPressed: () => Navigator.pop(dialog, true),
                      child: const Text('Discard and sign out')),
                  ],
                ),
              );
              if (confirmed != true) return;
            }
            await ref.read(sessionServiceProvider).signOut();
          }),
      ]));
  }
}
