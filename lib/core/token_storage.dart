import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _store = FlutterSecureStorage();

  static const _kAccess = 'access_token';
  static const _kRefresh = 'refresh_token';
  static const _kUserId = 'user_id';
  static const _kEmail = 'email';
  static const _kRole = 'role';

  Future<String?> get accessToken => _store.read(key: _kAccess);
  Future<String?> get refreshToken => _store.read(key: _kRefresh);
  Future<String?> get userId => _store.read(key: _kUserId);
  Future<String?> get email => _store.read(key: _kEmail);
  Future<String?> get role => _store.read(key: _kRole);

  Future<void> saveSession({
    required String access,
    required String refresh,
    String? userId,
    String? email,
  }) async {
    await _store.write(key: _kAccess, value: access);
    await _store.write(key: _kRefresh, value: refresh);
    if (userId != null) await _store.write(key: _kUserId, value: userId);
    if (email != null) await _store.write(key: _kEmail, value: email);
  }

  Future<void> saveRole(String role) => _store.write(key: _kRole, value: role);

  Future<void> clearSession() => _store.deleteAll();

  /// Hanya untuk pengujian manual.
  Future<void> corruptForTesting() async {
    await _store.write(key: _kAccess, value: 'token-rusak');
    await _store.write(key: _kRefresh, value: 'token-rusak');
  }
}
