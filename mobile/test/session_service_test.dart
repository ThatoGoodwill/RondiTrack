import 'dart:async';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/core/auth/auth_state.dart';
import 'package:ronditrack_mobile/core/auth/refresh_store.dart';
import 'package:ronditrack_mobile/core/auth/session_service.dart';
import 'package:ronditrack_mobile/core/config/app_config.dart';
import 'package:ronditrack_mobile/core/data/app_database.dart';
import 'package:ronditrack_mobile/core/network/session.dart';

Response<dynamic> freshToken(RequestOptions options, String cookie) =>
    Response<dynamic>(requestOptions: options, statusCode: 200,
      data: {'accessToken': 'access-$cookie',
        'expiresAt': '2030-11-30T00:00:00Z'},
      headers: Headers.fromMap({'set-cookie':
        ['refresh_token=$cookie; Path=/api/v1/auth; HttpOnly']}));

void main() {
  test('three concurrent expired requests share one rotating refresh', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = MemoryRefreshStore();
    await store.save('first');
    final raw = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    var refreshCount = 0;
    raw.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      refreshCount++;
      expect(options.headers['Cookie'], 'refresh_token=first');
      handler.resolve(freshToken(options, 'second'));
    }));
    final service = SessionService(raw, store,
      AppConfig(flavor: 'prod',
        apiBaseUrl: Uri.parse('https://example.invalid')),
      container.read(accessSessionProvider.notifier),
      container.read(fakeAuthProvider.notifier),
      container.read(authPhaseProvider.notifier), db);
    final results = await Future.wait([
      service.refresh(), service.refresh(), service.refresh(),
    ]);
    expect(refreshCount, 1);
    expect(results.every((item) => item?.token == 'access-second'), isTrue);
    expect(await store.read(), 'second');
    expect(container.read(fakeAuthProvider), 'authenticated');
  });

  test('a refresh finishing after local sign-out does not sign in again', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = MemoryRefreshStore();
    await store.save('first');
    final ready = Completer<void>();
    final release = Completer<void>();
    final raw = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    raw.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) async {
      if (options.path.endsWith('/refresh')) {
        ready.complete();
        await release.future;
        handler.resolve(freshToken(options, 'rotated'));
      } else {
        handler.resolve(Response<dynamic>(requestOptions: options,
          statusCode: 204));
      }
    }));
    final service = SessionService(raw, store,
      AppConfig(flavor: 'prod',
        apiBaseUrl: Uri.parse('https://example.invalid')),
      container.read(accessSessionProvider.notifier),
      container.read(fakeAuthProvider.notifier),
      container.read(authPhaseProvider.notifier), db);
    final oldRefresh = service.refresh();
    await ready.future;
    await service.signOut();
    release.complete();
    await oldRefresh;
    expect(container.read(accessSessionProvider), isNull);
    expect(await store.read(), isNull);
    expect(container.read(fakeAuthProvider), isNull);
    expect(container.read(authPhaseProvider), isA<AuthSignedOut>());
  });
}
