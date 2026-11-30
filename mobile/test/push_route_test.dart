import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/features/notifications/domain/push_route.dart';

void main() {
  const stokvel = '11111111-1111-4111-8111-111111111111';
  const cycle = '22222222-2222-4222-8222-222222222222';
  test('push contains IDs only and opens authenticated cycle route', () {
    final route = PushRoute.parse({
      'type': 'contribution_updated',
      'stokvelId': stokvel, 'cycleId': cycle,
    });
    expect(route?.location, '/stokvels/$stokvel/cycles/$cycle');
  });
  test('rejects unknown push types, malformed IDs, private data', () {
    expect(PushRoute.parse({
      'type': 'contribution_updated', 'stokvelId': '../secret',
      'cycleId': cycle}), isNull);
    expect(PushRoute.parse({
      'type': 'unknown', 'stokvelId': stokvel,
      'cycleId': cycle}), isNull);
    expect(PushRoute.parse({
      'type': 'payout_updated', 'stokvelId': stokvel,
      'cycleId': cycle, 'memberName': 'Private Name'}), isNull);
  });
}
