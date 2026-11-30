import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import 'session.dart';
import '../auth/session_service.dart';

/// Base URL is always supplied by the selected build flavour.
final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.load());

final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final session = ref.watch(sessionServiceProvider);
  final dio = Dio(BaseOptions(
    baseUrl: config.apiBaseUrl.toString(),
    connectTimeout: const Duration(seconds: 5),
    sendTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 20),
    responseType: ResponseType.json,
  ));
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      options.extra['startTime'] = DateTime.now();
      try {
        var current = ref.read(accessSessionProvider);
        if (current == null) {
          current = await session.refresh();
        }
        if (current != null && current.expiresAt.isBefore(
            DateTime.now().toUtc().add(const Duration(seconds: 45)))) {
          current = await session.refresh() ?? current;
        }
        if (current != null) {
          options.headers['Authorization'] = 'Bearer ${current.token}';
          options.extra['sentToken'] = current.token;
        }
        handler.next(options);
      } on Object catch (error) {
        handler.reject(DioException(requestOptions: options, error: error));
      }
    },
    onResponse: (response, handler) {
      logSafeRequest(response.requestOptions, response.statusCode,
        response.headers.value('X-Correlation-ID'));
      handler.next(response);
    },
    onError: (error, handler) async {
      final request = error.requestOptions;
      logSafeRequest(request, error.response?.statusCode,
        error.response?.headers.value('X-Correlation-ID'));
      if (error.response?.statusCode != 401 ||
          request.extra['replayed'] == true ||
          ref.read(accessSessionProvider) == null) {
        handler.next(error);
        return;
      }
      try {
        final oldToken = request.extra['sentToken'];
        var latest = ref.read(accessSessionProvider);
        // A 401 from a previous access token must not rotate the cookie twice.
        if (latest?.token == oldToken) {
          latest = await session.refresh();
        }
        if (latest == null) {
          handler.next(error);
          return;
        }
        request.headers['Authorization'] = 'Bearer ${latest.token}';
        request.extra['replayed'] = true;
        final answer = await session.raw.fetch<dynamic>(request);
        handler.resolve(answer);
      } on Object catch (caught) {
        handler.reject(caught is DioException ? caught : error);
      }
    },
  ));
  ref.onDispose(dio.close);
  return dio;
});

/// Privacy-preserving request summary: never logs a URL query, headers or body.
String safeRequestLine(RequestOptions options, int? status, String? reference) {
  final started = options.extra['startTime'];
  final elapsed = started is DateTime
      ? DateTime.now().difference(started).inMilliseconds
      : 0;
  final method = options.method.replaceAll(RegExp('[^A-Z]'), '');
  // Route path segments can be patient or membership identifiers: redact them.
  const safeSegments = {
    'api', 'v1', 'auth', 'login', 'me', 'home', 'stokvels',
    'cycles', 'contributions', 'payout', 'order', 'activity',
    'members', 'payouts', 'refresh', 'logout',
  };
  final path = options.uri.pathSegments.map((part) {
    if (part.isEmpty) return '';
    return safeSegments.contains(part) ? part : ':value';
  }).join('/');
  final safeRef = reference == null ? '-' :
      reference.replaceAll(RegExp(r'[^a-zA-Z0-9-]'), '');
  return '$method /$path ${status ?? 0} ${elapsed}ms ref=$safeRef';
}

void logSafeRequest(RequestOptions options, int? status, String? reference) {
  // No network payload, person, token, cookie, query, or request headers.
  // ignore: avoid_print
  print(safeRequestLine(options, status, reference));
}
