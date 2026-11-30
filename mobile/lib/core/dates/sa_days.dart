/// South Africa uses UTC+02:00 year round. Half-open UTC boundaries
/// preserve a South African calendar day even on a device set to London.
({DateTime startUtc, DateTime endUtc}) southAfricanDay(int year, int month, int day) {
  final start = DateTime.utc(year, month, day).subtract(const Duration(hours: 2));
  return (
    startUtc: start,
    endUtc: start.add(const Duration(days: 1)),
  );
}
