import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// SECRETS -> flutter_secure_storage.
///
/// Uses the Keychain on iOS and Keystore-backed encryption on Android.
class SecureStore {
  static const _storage = FlutterSecureStorage();
  static const _tokenKey = 'token';

  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<String?> readToken() async {
    try {
      return await _storage.read(key: _tokenKey);
    } catch (_) {
      // Unreadable, e.g. restored from a backup onto a phone without the key.
      // Treat it as logged out instead of crashing at launch.
      return null;
    }
  }

  Future<void> clear() => _storage.deleteAll();
}
