import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/ronditrack_app.dart';
import 'core/config/app_config.dart';
import 'core/network/client.dart';
import 'core/network/failure.dart';
import 'core/auth/session_manager.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final config = AppConfig.load();
  runApp(ProviderScope(
    overrides: [appConfigProvider.overrideWithValue(config)],
    retry: (attempt, error) =>
      error is OfflineFailure && attempt < 2
        ? Duration(milliseconds: 250 * (attempt + 1)) : null,
    child: _SessionGate(config: config)));
}

class _SessionGate extends ConsumerStatefulWidget {
  const _SessionGate({required this.config});
  final AppConfig config;

  @override
  ConsumerState<_SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends ConsumerState<_SessionGate> {
  @override
  void initState() {
    super.initState();
    unawaited(Future<void>.microtask(_restore));
  }

  Future<void> _restore() async {
    ref.read(sessionPhaseProvider.notifier).set(const RestoringSession());
    try {
      final restored = await ref.read(sessionManagerProvider).restore();
      if (restored == null) {
        ref.read(sessionPhaseProvider.notifier).set(const SignedOutSession());
      }
    } on UnauthorisedFailure {
      ref.read(sessionPhaseProvider.notifier).set(const SignedOutSession());
    } on Object {
      // An offline refresh is not a rejection of the persisted session.
      ref.read(sessionPhaseProvider.notifier)
          .set(const RestoringSession(offline: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final phase = ref.watch(sessionPhaseProvider);
    if (phase case RestoringSession(:final offline)) {
      return MaterialApp(home: Scaffold(
        body: Center(child: offline
          ? Column(mainAxisSize: MainAxisSize.min, children: [
              const Text("Can't reach RondiTrack right now."),
              TextButton(onPressed: _restore, child: const Text('Try again')),
              TextButton(onPressed: () =>
                ref.read(sessionManagerProvider).clearLocal(),
                child: const Text('Sign out')),
            ])
          : const CircularProgressIndicator()),
      ));
    }
    return RondiTrackApp(config: widget.config);
  }
}
