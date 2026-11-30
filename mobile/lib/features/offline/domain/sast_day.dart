/// South Africa is UTC+02:00 year-round. Never use the phone's local zone.
({DateTime startUtc, DateTime endUtc}) sastDayBounds(
    int year, int month, int day) {
  final midnightUtc = DateTime.utc(year, month, day).subtract(
      const Duration(hours: 2));
  return (startUtc: midnightUtc,
    endUtc: midnightUtc.add(const Duration(days: 1)));
}

String dateOnlySast(DateTime instantUtc) {
  final sast = instantUtc.toUtc().add(const Duration(hours: 2));
  return '${sast.year.toString().padLeft(4, '0')}-'
      '${sast.month.toString().padLeft(2, '0')}-'
      '${sast.day.toString().padLeft(2, '0')}';
}
