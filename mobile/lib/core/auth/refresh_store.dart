import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class RefreshStore {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> clear();
}

/// The only persistent personal credential is an opaque refresh token.
/// Android backup is disabled by the native flavour setup.
class SecureRefreshStore implements RefreshStore {
  SecureRefreshStore(this.storage);
  final FlutterSecureStorage storage;
  static const _key = 'ronditrack_refresh';

  @override
  Future<String?> read() => storage.read(key: _key);
  @override
  Future<void> write(String value) => storage.write(key: _key, value: value);
  @override
  Future<void> clear() => storage.delete(key: _key);
}

final refreshStoreProvider = Provider<RefreshStore>(
  (ref) => SecureRefreshStore(const FlutterSecureStorage()),
);

class MemoryRefreshStore implements RefreshStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String token) async => value = token;
  @override
  Future<void> clear() async => value = null;
}
