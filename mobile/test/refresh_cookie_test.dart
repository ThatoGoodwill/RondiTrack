import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/core/auth/refresh_store.dart';

void main() {
  test('refresh token is selected by exact configured cookie name', () {
    final lines = [
      'csrf=other; Path=/; Secure',
      'refresh_token=stored-123; Path=/api/v1/auth; HttpOnly; Secure',
      'refresh_token_extra=wrong; Path=/',
    ];
    expect(readRefreshCookie(lines, 'refresh_token'), 'stored-123');
    expect(readRefreshCookie(lines, 'missing'), isNull);
    expect(readRefreshCookie(null, 'refresh_token'), isNull);
  });

  test('memory store can save and wipe without the native Keystore', () async {
    final store = MemoryRefreshStore();
    await store.save('rotating-secret');
    expect(await store.read(), 'rotating-secret');
    await store.clear();
    expect(await store.read(), isNull);
  });
}
