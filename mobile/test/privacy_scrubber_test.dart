import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/core/privacy/safe_reporting.dart';

void main() {
  test('scrubber drops every arbitrary field, keeps only safe trace', () {
    final event = <String, Object?>{
      'category': 'server',
      'correlationId': 'trace-123',
      'message': 'Lerato paid R\u00a01 250,50',
      'email': 'lerato@example.com',
      'token': 'Bearer SECRET_TOKEN',
      'filename': 'Thandi_proof_Nov.jpg',
      'breadcrumbs': ['R\u00a01 250,50', 'Thandi_proof_Nov.jpg'],
      'request': {'url': '/?email=lerato@example.com'},
      'user': {'name': 'Lerato'},
      'tags': {'proof': 'Thandi_proof_Nov.jpg'},
    };
    final payload = scrubReport(event).toPayload().toString();
    expect(payload, contains('trace-123'));
    for (final value in ['Lerato', 'Thandi', '250', 'email',
      'SECRET_TOKEN', 'proof', 'example.com']) {
      expect(payload.contains(value), isFalse);
    }
  });
  test('analytics accepts only event names and member/stokvel IDs', () {
    final analytics = RecordingAnalytics();
    analytics.capture('view_stokvel', stokvelId: 'id-1', memberId: 'id-2');
    // ignore: cascade_invocations
    analytics.capture('balance_R500', stokvelId: 'id-1', memberId: 'id-2');
    expect(analytics.events.length, 1);
    expect(analytics.events.single.keys,
      containsAll(['event', 'stokvelId', 'memberId']));
  });
}
