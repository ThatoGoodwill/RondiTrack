import 'package:flutter_test/flutter_test.dart';
import 'package:ronditrack_mobile/features/offline/domain/sast_day.dart';

void main() {
  test('00:30 in Johannesburg on 1 November is still October UTC', () {
    final utc = DateTime.utc(2026, 10, 31, 22, 30);
    final bounds = sastDayBounds(2026, 11, 1);
    expect(utc.isAfter(bounds.startUtc), isTrue);
    expect(utc.isBefore(bounds.endUtc), isTrue);
    expect(dateOnlySast(utc), '2026-11-01');
    expect(bounds.startUtc, DateTime.utc(2026, 10, 31, 22));
    expect(bounds.endUtc, DateTime.utc(2026, 11, 1, 22));
  });
}
