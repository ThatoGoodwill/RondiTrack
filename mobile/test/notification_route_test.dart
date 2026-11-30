import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/core/notifications/notification_route.dart';

void main() {
  test('notification path uses only safe IDs', () {
    const stokvel = '11111111-1111-4111-8111-111111111111';
    const cycle = '22222222-2222-4222-8222-222222222222';
    expect(routeFromPush({'type': 'contribution_updated',
      'stokvelId': stokvel, 'cycleId': cycle}),
      '/stokvels/$stokvel/cycles/$cycle');
    expect(routeFromPush({'type': 'other',
      'stokvelId': stokvel, 'cycleId': cycle}), isNull);
    expect(routeFromPush({'type': 'contribution_updated',
      'stokvelId': '../unsafe', 'cycleId': cycle}), isNull);
    expect(routeFromPush({'type': 'contribution_updated',
      'stokvelId': stokvel, 'cycleId': cycle, 'amount': 'R 500'}), isNull);
  });

  test('the lock-screen words reveal no personal amount or decision', () {
    expect(publicNotificationTitle, 'RondiTrack');
    for (final forbidden in ['Lerato', 'R ', 'Paid', 'confirmed',
      'accepted', 'Mabena']) {
      expect(publicNotificationBody.contains(forbidden), isFalse);
    }
  });
}
