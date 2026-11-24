import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// §13.2 / §14.1: tokens live in platform secure storage (Keystore/Keychain
/// via flutter_secure_storage), never in plain SharedPreferences or app code.
class SecureTokenStore {
  SecureTokenStore({FlutterSecureStorage? storage}) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _userIdKey = 'user_id';
  static const _deviceIdKey = 'device_id';

  Future<void> save({
    required String accessToken,
    required String refreshToken,
    required String userId,
    required String deviceId,
  }) async {
    await Future.wait([
      _storage.write(key: _accessTokenKey, value: accessToken),
      _storage.write(key: _refreshTokenKey, value: refreshToken),
      _storage.write(key: _userIdKey, value: userId),
      _storage.write(key: _deviceIdKey, value: deviceId),
    ]);
  }

  Future<String?> get accessToken => _storage.read(key: _accessTokenKey);
  Future<String?> get refreshToken => _storage.read(key: _refreshTokenKey);
  Future<String?> get userId => _storage.read(key: _userIdKey);

  Future<void> updateAccessToken(String accessToken) => _storage.write(key: _accessTokenKey, value: accessToken);
  Future<void> updateRefreshToken(String refreshToken) => _storage.write(key: _refreshTokenKey, value: refreshToken);

  /// "Sign out" locally — clears this device's tokens. Does not itself call
  /// the server; AuthRepository.signOut() does both (§4.1: sign out).
  Future<void> clear() async {
    await Future.wait([
      _storage.delete(key: _accessTokenKey),
      _storage.delete(key: _refreshTokenKey),
      _storage.delete(key: _userIdKey),
      _storage.delete(key: _deviceIdKey),
    ]);
  }
}
