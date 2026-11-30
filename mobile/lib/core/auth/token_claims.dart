import 'dart:convert';

/// JWT payload is read for routing/request fields only; the API validates the
/// signed token. Never use this unverified payload to authorise actions.
String? userIdFromAccessToken(String token) {
  try {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    final raw = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
    final data = jsonDecode(raw);
    return data is Map ? data['sub'] as String? : null;
  } on Object {
    return null;
  }
}
