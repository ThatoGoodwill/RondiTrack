import 'dart:async';
import 'package:dio/dio.dart';
import '../../features/offline/data/rondi_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/client.dart';
import '../network/failure.dart';
import '../network/failure_mapper.dart';
import '../network/session.dart';
import 'auth_state.dart';
import 'refresh_store.dart';

/// Only the auth transport ever sends the refresh cookie.
final authTransportProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final dio = Dio(BaseOptions(
    baseUrl: config.apiBaseUrl.toString(),
    connectTimeout: const Duration(seconds: 5),
    sendTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 10),
  ));
  ref.onDispose(dio.close);
  return dio;
});

sealed class SessionPhase {
  const SessionPhase();
}
final class RestoringSession extends SessionPhase {
  const RestoringSession({this.offline = false});
  final bool offline;
}
final class SignedOutSession extends SessionPhase {
  const SignedOutSession();
}
final class SignedInSession extends SessionPhase {
  const SignedInSession();
}

class SessionPhaseController extends Notifier<SessionPhase> {
  @override
  SessionPhase build() => const RestoringSession();
  void set(SessionPhase phase) => state = phase;
}

final sessionPhaseProvider =
    NotifierProvider<SessionPhaseController, SessionPhase>(
  SessionPhaseController.new,
);

/// Parse only the cookie whose name the flavour config explicitly declares.
String? readRefreshCookie(List<String> setCookieHeaders, String cookieName) {
  if (cookieName.isEmpty) throw StateError('Missing refreshCookieName');
  for (final header in setCookieHeaders) {
    final match = RegExp('^${RegExp.escape(cookieName)}=([^;]*)')
        .firstMatch(header.trim());
    if (match != null && match.group(1)!.isNotEmpty) return match.group(1);
  }
  return null;
}

/// Authentication requests never go through the bearer/session interceptor,
/// so refreshing cannot recursively intercept itself.
class SessionManager {
  SessionManager({
    required this.dio,
    required this.store,
    required this.cookieName,
    required this.onSignedIn,
    required this.onSignedOut,
  });

  final Dio dio;
  final RefreshStore store;
  final String cookieName;
  final void Function(AccessSession, String) onSignedIn;
  final FutureOr<void> Function() onSignedOut;

  AccessSession? current;
  Future<AccessSession>? _refreshing;
  int _generation = 0;

  Future<AccessSession> signIn(String email, String password,
      {String persona = 'authenticated'}) async {
    final epoch = ++_generation;
    try {
      final response = await dio.post<dynamic>('/api/v1/auth/login',
          data: {'email': email, 'password': password});
      return await _accept(response, epoch, persona);
    } on Object catch (error) {
      throw mapFailure(error);
    }
  }

  Future<void> register(Map<String, dynamic> body) async {
    try {
      await dio.post<dynamic>('/api/v1/auth/register', data: body);
    } on Object catch (error) {
      throw mapFailure(error);
    }
  }

  Future<AccessSession> _accept(Response<dynamic> response,
      int epoch, String persona) async {
    final newCookie = readRefreshCookie(
      response.headers['set-cookie'] ?? const <String>[], cookieName);
    if (newCookie == null) throw const UnexpectedFailure();
    final body = Map<String, dynamic>.from(response.data as Map);
    final session = AccessSession(
      body['accessToken'] as String,
      DateTime.parse(body['expiresAt'] as String).toUtc());
    if (epoch != _generation) throw const UnauthorisedFailure();
    await store.write(newCookie);
    if (epoch != _generation) {
      await store.clear();
      throw const UnauthorisedFailure();
    }
    current = session;
    onSignedIn(session, persona);
    return session;
  }

  Future<AccessSession?> restore() async {
    final token = await store.read();
    if (token == null) return null;
    return refresh();
  }

  /// Single flight. A second 401 using a replaced token must NOT rotate again.
  Future<AccessSession> refreshAfter401(String? sentToken) {
    if (current case final session?) {
      if (sentToken != session.token) return Future.value(session);
    }
    return refresh();
  }

  Future<AccessSession?> ensureFresh() async {
    final session = current;
    if (session == null) return null;
    if (session.expiresAt.difference(DateTime.now().toUtc()) >
        const Duration(seconds: 45)) return session;
    return refresh();
  }

  Future<AccessSession> refresh() =>
      _refreshing ??= _refreshOnce().whenComplete(() => _refreshing = null);

  Future<AccessSession> _refreshOnce() async {
    final epoch = _generation;
    final cookie = await store.read();
    if (cookie == null) throw const UnauthorisedFailure();
    try {
      final response = await dio.post<dynamic>('/api/v1/auth/refresh',
          options: Options(headers: {'Cookie': '$cookieName=$cookie'}));
      return await _accept(response, epoch, 'authenticated');
    } on DioException catch (error) {
      final failure = mapFailure(error);
      // Only the refresh endpoint's own 401 invalidates the session.
      if (failure is UnauthorisedFailure && epoch == _generation) {
        await clearLocal();
      }
      throw failure;
    }
  }

  Future<void> clearLocal() async {
    ++_generation;
    current = null;
    await onSignedOut();
    await store.clear();
  }

  Future<void> signOut() async {
    final cookie = await store.read();
    await clearLocal(); // Do not wait for network to protect a shared phone.
    if (cookie == null) return;
    try {
      await dio.post<dynamic>('/api/v1/auth/logout',
        options: Options(headers: {'Cookie': '$cookieName=$cookie'},
          sendTimeout: const Duration(seconds: 2),
          receiveTimeout: const Duration(seconds: 2)));
    } on Object {
      // Credentials were already cleared locally; logout is best-effort.
    }
  }
}

final sessionManagerProvider = Provider<SessionManager>((ref) {
  return SessionManager(
    dio: ref.watch(authTransportProvider),
    store: ref.watch(refreshStoreProvider),
    cookieName: ref.watch(appConfigProvider).refreshCookieName,
    onSignedIn: (session, persona) {
      ref.read(accessSessionProvider.notifier)
          .start(session.token, session.expiresAt);
      ref.read(fakeAuthProvider.notifier).signIn(persona);
      ref.read(sessionPhaseProvider.notifier).set(const SignedInSession());
    },
    onSignedOut: () async {
      ref.read(accessSessionProvider.notifier).clear();
      ref.read(fakeAuthProvider.notifier).signOut();
      ref.read(sessionPhaseProvider.notifier).set(const SignedOutSession());
      await ref.read(rondiDatabaseProvider).wipeAll();
    },
  );
});
