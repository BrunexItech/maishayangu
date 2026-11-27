import 'package:dio/dio.dart';
import '../network/api_client.dart';
import 'secure_token_store.dart';

class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// §4.1: phone-OTP sign-up/sign-in and sign-out, talking to
/// backend/src/modules/auth/router.ts. Never holds or logs an OTP itself —
/// that lives server-side only.
class AuthRepository {
  AuthRepository(this._apiClient, this._tokenStore);

  final ApiClient _apiClient;
  final SecureTokenStore _tokenStore;

  /// Returns the dev-only OTP code when the backend has no real SMS
  /// provider wired up yet (NODE_ENV != production there) — never present
  /// once a real one is, so there is no code path that could show a real
  /// code on screen.
  Future<String?> requestOtp(String phone) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>('/auth/otp/request', data: {'phone': phone});
      return response.data?['devOtp'] as String?;
    } on DioException catch (e) {
      throw AuthException(_extractMessage(e) ?? 'Could not send a code. Please try again.');
    }
  }

  Future<void> verifyOtp({
    required String phone,
    required String code,
    required DateTime dateOfBirth,
    required String deviceName,
  }) async {
    try {
      final response = await _apiClient.dio.post<dynamic>('/auth/otp/verify', data: {
        'phone': phone,
        'code': code,
        'dateOfBirth': dateOfBirth.toIso8601String(),
        'deviceName': deviceName,
      });
      final data = response.data as Map<String, dynamic>;
      await _tokenStore.save(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
        userId: data['userId'] as String,
        deviceId: data['deviceId'] as String,
      );
    } on DioException catch (e) {
      throw AuthException(_extractMessage(e) ?? 'That code didn\'t work. Please try again.');
    }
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
