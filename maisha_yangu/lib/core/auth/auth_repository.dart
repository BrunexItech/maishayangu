import 'package:dio/dio.dart';
import '../network/api_client.dart';
import 'secure_token_store.dart';

class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Standard email + password sign-up/sign-in and sign-out, talking to
/// backend/src/modules/auth/router.ts. The password itself never touches
/// local storage — only the resulting access/refresh tokens do.
class AuthRepository {
  AuthRepository(this._apiClient, this._tokenStore);

  final ApiClient _apiClient;
  final SecureTokenStore _tokenStore;

  Future<void> register({
    required String email,
    required String password,
    required DateTime dateOfBirth,
    required String deviceName,
  }) async {
    try {
      final response = await _apiClient.dio.post<dynamic>('/auth/register', data: {
        'email': email,
        'password': password,
        'dateOfBirth': dateOfBirth.toIso8601String(),
        'deviceName': deviceName,
      });
      await _saveSession(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw AuthException(_extractMessage(e) ?? 'Could not create your account. Please try again.');
    }
  }

  Future<void> login({required String email, required String password, required String deviceName}) async {
    try {
      final response = await _apiClient.dio.post<dynamic>('/auth/login', data: {
        'email': email,
        'password': password,
        'deviceName': deviceName,
      });
      await _saveSession(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw AuthException(_extractMessage(e) ?? 'Incorrect email or password.');
    }
  }

  Future<void> _saveSession(Map<String, dynamic> data) {
    return _tokenStore.save(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      userId: data['userId'] as String,
      deviceId: data['deviceId'] as String,
    );
  }

  Future<bool> isSignedIn() async => (await _tokenStore.accessToken) != null;

  /// §4.1 "sign out": clears this device's session locally. Revoking the
  /// device server-side ("sign out everywhere") is a separate, explicit
  /// action surfaced in settings (POST /auth/devices/revoke-all), not implied
  /// by every sign-out.
  Future<void> signOut() => _tokenStore.clear();

  String? _extractMessage(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['message'] is String) return data['message'] as String;
    return null;
  }
}
