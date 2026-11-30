import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import '../network/client.dart' show appConfigProvider;
import '../network/failure.dart';
import '../network/failure_mapper.dart';
import '../network/session.dart';
import 'auth_state.dart';
import 'refresh_store.dart';
import '../data/app_database.dart';
import '../data/database_provider.dart';

sealed class AuthPhase {
  const AuthPhase();
}
class AuthSignedOut extends AuthPhase { const AuthSignedOut(); }
class AuthRestoring extends AuthPhase { const AuthRestoring(); }
class AuthSignedIn extends AuthPhase { const AuthSignedIn(); }
class AuthOffline extends AuthPhase { const AuthOffline(); }

class AuthPhaseController extends Notifier<AuthPhase> {
  @override
  AuthPhase build() => const AuthRestoring();
  void change(AuthPhase value) => state = value;
}
final authPhaseProvider = NotifierProvider<AuthPhaseController, AuthPhase>(
  AuthPhaseController.new,
);

class SessionService {
  SessionService(this.raw, this.store, this.config, this.access,
      this.identity, this.phase, this.db);

  /// No session interceptor on this client: refresh cannot wait on itself.
  final Dio raw;
  final RefreshStore store;
  final AppConfig config;
  final AccessSessionController access;
  final FakeAuth identity;
  final AuthPhaseController phase;
  final AppDatabase db;
  Future<AccessSession?>? _inflight;
  int _generation = 0;

  Future<AccessSession> _tokenResponse(Response<dynamic> response) async {
    final data = Map<String, dynamic>.from(response.data as Map);
    final cookie = readRefreshCookie(
      response.headers['set-cookie'], config.refreshCookieName);
    if (cookie == null || cookie.isEmpty) {
      throw const UnexpectedFailure();
    }
    await store.save(cookie);
    return AccessSession(
      data['accessToken'] as String,
      DateTime.parse(data['expiresAt'] as String).toUtc(),
    );
  }

  Future<AccessSession> signIn(String email, String password,
      {String persona = 'authenticated'}) async {
    // A different member must not inherit existing session data.
    await clearLocal();
    final generation = _generation;
    try {
      final response = await raw.post<dynamic>('/api/v1/auth/login',
        data: {'email': email, 'password': password});
      if (_generation != generation) throw const UnauthorisedFailure();
      final session = await _tokenResponse(response);
      if (_generation != generation) {
        await store.clear();
        throw const UnauthorisedFailure();
      }
      access.start(session.token, session.expiresAt);
      identity.signIn(persona);
      phase.change(const AuthSignedIn());
      return session;
    } on Object catch (error) {
      final failure = mapFailure(error);
      if (failure is UnauthorisedFailure) {
        throw const RuleFailure('Email or password is incorrect.');
      }
      throw failure;
    }
  }

  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String dateOfBirth,
    required String password,
  }) async {
    try {
      await raw.post<dynamic>('/api/v1/auth/register', data: {
        'firstName': firstName, 'lastName': lastName,
        'email': email, 'dateOfBirth': dateOfBirth, 'password': password,
      });
      // API returns 201 UserResponse, not a session. Sign in separately.
    } on Object catch (error) {
      final failure = mapFailure(error);
      if (failure is ConflictFailure) {
        throw const RuleFailure('That email address is already registered.');
      }
      throw failure;
    }
  }

  Future<AccessSession?> refresh() {
    final existing = _inflight;
    if (existing != null) return existing;
    final generation = _generation;
    final future = _doRefresh(generation);
    _inflight = future;
    unawaited(future.then<void>((_) {}, onError: (Object _, StackTrace _) {})
        .whenComplete(() {
      if (identical(_inflight, future)) _inflight = null;
    }));
    return future;
  }

  Future<AccessSession?> _doRefresh(int generation) async {
    final cookie = await store.read();
    if (cookie == null || cookie.isEmpty) return null;
    try {
      final response = await raw.post<dynamic>('/api/v1/auth/refresh',
        options: Options(headers: {
          'Cookie': '${config.refreshCookieName}=$cookie',
        }));
      if (_generation != generation) return null;
      final session = await _tokenResponse(response);
      if (_generation != generation) {
        await store.clear();
        return null;
      }
      access.start(session.token, session.expiresAt);
      identity.signIn('authenticated');
      phase.change(const AuthSignedIn());
      return session;
    } on DioException catch (error) {
      if (_generation != generation) return null;
      if (error.response?.statusCode == 401) {
        await clearLocal();
        return null;
      }
      throw mapFailure(error);
    }
  }

  Future<void> restore() async {
    phase.change(const AuthRestoring());
    try {
      final cookie = await store.read();
      if (cookie == null || cookie.isEmpty) {
        phase.change(const AuthSignedOut());
        return;
      }
      final session = await refresh();
      if (session == null) {
        phase.change(const AuthSignedOut());
      }
    } on OfflineFailure {
      phase.change(const AuthOffline());
    } on Object {
      phase.change(const AuthOffline());
    }
  }

  void continueOffline() {
    identity.signIn('authenticated');
    phase.change(const AuthSignedIn());
  }

  Future<void> clearLocal() async {
    _generation++;
    _inflight = null;
    access.clear();
    identity.signOut();
    phase.change(const AuthSignedOut());
    await store.clear();
    await db.wipeMemberData();
  }

  Future<void> signOut() async {
    final cookie = await store.read();
    await clearLocal(); // wipe before any network request
    if (cookie == null || cookie.isEmpty) return;
    try {
      await raw.post<dynamic>('/api/v1/auth/logout',
        options: Options(
          headers: {'Cookie': '${config.refreshCookieName}=$cookie'},
          sendTimeout: const Duration(seconds: 3),
          receiveTimeout: const Duration(seconds: 3),
        ));
    } on Object {
      // Local sign-out wins, even when the network is gone.
    }
  }
}

final sessionServiceProvider = Provider<SessionService>((ref) {
  final config = ref.watch(appConfigProvider);
  final raw = Dio(BaseOptions(
    baseUrl: config.apiBaseUrl.toString(),
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 10),
    sendTimeout: const Duration(seconds: 10),
  ));
  ref.onDispose(raw.close);
  return SessionService(
    raw, ref.watch(refreshStoreProvider), config,
    ref.read(accessSessionProvider.notifier),
    ref.read(fakeAuthProvider.notifier),
    ref.read(authPhaseProvider.notifier),
    ref.watch(appDatabaseProvider),
  );
});
