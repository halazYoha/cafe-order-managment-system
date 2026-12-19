import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Thin wrapper around FlutterSecureStorage.
/// All token and session data is stored here.
class SecureStorage {
  SecureStorage._();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  static const _keyToken = 'auth_token';
  static const _keyRole = 'user_role';
  static const _keyUserId = 'user_id';
  static const _keyUsername = 'username';
  static const _keyFullName = 'full_name';

  // ── Token ──────────────────────────────────────────────────────────────────

  static Future<void> saveToken(String token) =>
      _storage.write(key: _keyToken, value: token);

  static Future<String?> getToken() => _storage.read(key: _keyToken);

  static Future<void> deleteToken() => _storage.delete(key: _keyToken);

  // ── User session ───────────────────────────────────────────────────────────

  static Future<void> saveSession({
    required String token,
    required String role,
    required int userId,
    required String username,
    required String fullName,
  }) async {
    await Future.wait([
      _storage.write(key: _keyToken, value: token),
      _storage.write(key: _keyRole, value: role),
      _storage.write(key: _keyUserId, value: userId.toString()),
      _storage.write(key: _keyUsername, value: username),
      _storage.write(key: _keyFullName, value: fullName),
    ]);
  }

  static Future<String?> getRole() => _storage.read(key: _keyRole);

  static Future<int?> getUserId() async {
    final v = await _storage.read(key: _keyUserId);
    return v != null ? int.tryParse(v) : null;
  }

  static Future<String?> getUsername() => _storage.read(key: _keyUsername);

  static Future<String?> getFullName() => _storage.read(key: _keyFullName);

  // ── Clear all (logout) ─────────────────────────────────────────────────────

  static Future<void> clearAll() async {
    await Future.wait([
      _storage.delete(key: _keyToken),
      _storage.delete(key: _keyRole),
      _storage.delete(key: _keyUserId),
      _storage.delete(key: _keyUsername),
      _storage.delete(key: _keyFullName),
    ]);
  }

  // ── Convenience ───────────────────────────────────────────────────────────

  static Future<bool> hasToken() async {
    final t = await getToken();
    return t != null && t.isNotEmpty;
  }
}
