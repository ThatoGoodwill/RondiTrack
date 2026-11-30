import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/core/routing/auth_redirect.dart';

void main() {
  test('signed-out invite link survives login', () {
    const target = '/join/secret-code';
    final redirected = authRedirect(location: target, persona: null);
    expect(redirected, '/sign-in?from=%2Fjoin%2Fsecret-code');
    expect(authRedirect(location: redirected!, persona: 'authenticated',
      rememberedAddress: target), target);
  });
  test('external join redirection cannot replace internal address', () {
    expect(safeInternalAddress('//bad.example/join/code'), isNull);
    expect(safeInternalAddress('https://bad.example'), isNull);
  });
}
