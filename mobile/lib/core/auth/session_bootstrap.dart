import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import 'session_service.dart';
import '../../app/ronditrack_app.dart';

class SessionBootstrap extends ConsumerStatefulWidget {
  const SessionBootstrap({required this.config, super.key});
  final AppConfig config;
  @override
  ConsumerState<SessionBootstrap> createState() => _SessionBootstrapState();
}

class _SessionBootstrapState extends ConsumerState<SessionBootstrap> {
  @override
  void initState() {
    super.initState();
    unawaited(Future<void>.microtask(() => ref.read(sessionServiceProvider).restore()));
  }
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authPhaseProvider);
    if (state is AuthRestoring) {
      return const MaterialApp(home: Scaffold(body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Restoring your session…'),
        ]))));
    }
    if (state is AuthOffline) {
      return MaterialApp(home: Scaffold(body: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Could not reach RondiTrack. Your session is still saved.'),
          TextButton(onPressed: () => ref.read(sessionServiceProvider).restore(),
            child: const Text('Try again')),
          TextButton(onPressed: () =>
            ref.read(sessionServiceProvider).continueOffline(),
            child: const Text('View saved stokvels offline')),
          TextButton(onPressed: () => ref.read(sessionServiceProvider).signOut(),
            child: const Text('Sign out')),
        ]))));
    }
    return RondiTrackApp(config: widget.config);
  }
}
