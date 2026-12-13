import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/kv_store.dart';
import '../data/auth/identity_store.dart';

/// [KeyValueStore] backed by shared_preferences (read from memory, written
/// through).
final class PrefsStore implements KeyValueStore {
  const PrefsStore(this._prefs);

  final SharedPreferencesWithCache _prefs;

  static Future<PrefsStore> open(Set<String> keys) async => PrefsStore(
    await SharedPreferencesWithCache.create(
      cacheOptions: SharedPreferencesWithCacheOptions(allowList: keys),
    ),
  );

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) => _prefs.setString(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);
}

/// [SecretStore] backed by the Keychain (iOS) and the Android Keystore.
final class SecureSecretStore implements SecretStore {
  const SecureSecretStore();

  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String? value) =>
      value == null ? _storage.delete(key: key) : _storage.write(key: key, value: value);
}
