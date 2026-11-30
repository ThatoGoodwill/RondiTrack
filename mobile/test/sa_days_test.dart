import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/core/dates/sa_days.dart';

void main() {
  test('00:30 SAST on 1 November is still October in UTC', () {
    final day = southAfricanDay(2026, 11, 1);
    final event = DateTime.utc(2026, 10, 31, 22, 30);
    expect(event.isBefore(day.startUtc), isFalse);
    expect(event.isBefore(day.endUtc), isTrue);
    expect(day.startUtc.toIso8601String(), '2026-10-31T22:00:00.000Z');
    expect(day.endUtc.toIso8601String(), '2026-11-01T22:00:00.000Z');
  });
}
