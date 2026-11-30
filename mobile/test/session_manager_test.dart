import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/core/auth/refresh_store.dart';
import 'package:ronditrack_mobile/core/auth/session_manager.dart';
import 'package:ronditrack_mobile/core/network/failure.dart';
import 'package:ronditrack_mobile/core/network/session.dart';

void main() {
  test('cookie selection finds exact configured name among several headers', () {
    expect(readRefreshCookie([
      'unrelated=foo; Path=/',
      'refresh_token=abc123; HttpOnly; Secure; Path=/api/v1/auth',
    ], 'refresh_token'), 'abc123');
    expect(readRefreshCookie(['x=abc'], 'refresh_token'), isNull);
  });

  test('three simultaneous requests share one rotating refresh', () async {
    final store = MemoryRefreshStore()..value = 'old';
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    var calls = 0;
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      calls++;
      expect(options.path, '/api/v1/auth/refresh');
      expect(options.headers['Cookie'], 'refresh_token=old');
      handler.resolve(Response<dynamic>(
        requestOptions: options, statusCode: 200,
        headers: Headers.fromMap({'set-cookie': ['refresh_token=new; Path=/api/v1/auth']}),
        data: {'accessToken': 'new_access',
          'expiresAt': '2030-01-01T00:00:00Z'}));
    }));
    final session = SessionManager(dio: dio, store: store,
      cookieName: 'refresh_token',
      onSignedIn: (_, _) {},
      onSignedOut: () {});
    final responses = await Future.wait([session.refresh(), session.refresh(), session.refresh()]);
    expect(responses.map((v) => v.token), everyElement('new_access'));
    expect(calls, 1);
    expect(store.value, 'new');
  });

  test('refresh finishing after sign-out cannot sign anybody back in', () async {
    final store = MemoryRefreshStore()..value = 'old';
    final pending = Completer<void>();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
      if (options.path.endsWith('/logout')) {
        handler.resolve(Response<dynamic>(requestOptions: options, statusCode: 204));
        return;
      }
      await pending.future;
      handler.resolve(Response<dynamic>(requestOptions: options,
        statusCode: 200,
        headers: Headers.fromMap({'set-cookie': ['refresh_token=new']}),
        data: {'accessToken':'late', 'expiresAt':'2030-01-01T00:00:00Z'}));
    }));
    var signIns = 0;
    final session = SessionManager(dio: dio, store: store,
      cookieName: 'refresh_token',
      onSignedIn: (_, _) => signIns++,
      onSignedOut: () {});
    final refreshing = session.refresh();
    await Future<void>.delayed(Duration.zero);
    await session.signOut();
    pending.complete();
    await expectLater(refreshing, throwsA(isA<UnauthorisedFailure>()));
    expect(signIns, 0);
    expect(store.value, isNull);
  });
}
