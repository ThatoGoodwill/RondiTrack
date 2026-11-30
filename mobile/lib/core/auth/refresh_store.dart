import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Only the refresh cookie value is persisted. Access JWTs stay in memory.
abstract interface class RefreshStore {
  Future<String?> read();
  Future<void> save(String value);
  Future<void> clear();
}

class SecureRefreshStore implements RefreshStore {
  const SecureRefreshStore(this.storage);
  final FlutterSecureStorage storage;
  static const key = 'ronditrack.refresh';

  @override
  Future<String?> read() => storage.read(key: key);
  @override
  Future<void> save(String value) => storage.write(key: key, value: value);
  @override
  Future<void> clear() => storage.delete(key: key);
}

class MemoryRefreshStore implements RefreshStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> save(String value) async { this.value = value; }
  @override
  Future<void> clear() async { value = null; }
}

final refreshStoreProvider = Provider<RefreshStore>(
  (ref) => const SecureRefreshStore(FlutterSecureStorage()),
);

/// Read exactly one cookie by configured name, not a similarly-named cookie.
String? readRefreshCookie(List<String>? headers, String cookieName) {
  if (headers == null || cookieName.isEmpty) return null;
  for (final header in headers) {
    for (final part in header.split(RegExp(r',(?=[^;,\s]+=)'))) {
      final first = part.split(';').first.trim();
      final separator = first.indexOf('=');
      if (separator < 1) continue;
      if (first.substring(0, separator) == cookieName) {
        return first.substring(separator + 1);
      }
    }
  }
  return null;
}
