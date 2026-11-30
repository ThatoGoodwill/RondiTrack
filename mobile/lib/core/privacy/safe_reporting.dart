/// A conservative telemetry boundary. No arbitrary messages or exception
/// strings leave the device. Only a server-generated correlation ID and a
/// small predefined category are allowed.
class SafeReport {
  const SafeReport({required this.category, this.correlationId});
  final String category;
  final String? correlationId;
  Map<String, String> toPayload() {
    final payload = <String, String>{'category': category};
    final reference = correlationId;
    if (reference != null) payload['correlationId'] = reference;
    return payload;
  }
}

SafeReport scrubReport(Map<String, Object?> event) {
  final rawCategory = event['category'];
  const categories = {'server', 'unexpected', 'serialization', 'crash'};
  final category = rawCategory is String && categories.contains(rawCategory)
      ? rawCategory : 'unexpected';
  final rawRef = event['correlationId'];
  final reference = rawRef is String &&
      RegExp(r'^[a-zA-Z0-9-]{1,100}$').hasMatch(rawRef)
      ? rawRef : null;
  return SafeReport(category: category, correlationId: reference);
}

/// Explicit event names and ID-only payloads, no balances or names.
abstract interface class SafeAnalytics {
  void capture(String event, {required String stokvelId,
    required String memberId});
}

class RecordingAnalytics implements SafeAnalytics {
  final List<Map<String, String>> events = [];
  @override
  void capture(String event, {required String stokvelId,
      required String memberId}) {
    if (!const {'view_stokvel', 'payment_queued', 'payment_confirmed'}
      .contains(event)) return;
    events.add({'event': event, 'stokvelId': stokvelId,
      'memberId': memberId});
  }
}
