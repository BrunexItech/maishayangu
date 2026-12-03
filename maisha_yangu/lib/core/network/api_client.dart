import 'package:dio/dio.dart';
import '../auth/secure_token_store.dart';
import 'api_config.dart';

/// A single Dio instance shared by every repository. Attaches the access
/// token to every request and, on a 401, refreshes it once (rotating the
/// refresh token server-side, §4.1/§13.2) and retries the original request
/// exactly once — never loops, so a genuinely invalid session surfaces as a
/// real 401 the UI can act on (sign the user out) instead of retrying forever.
class ApiClient {
  ApiClient(this._tokenStore) : dio = Dio(BaseOptions(baseUrl: ApiConfig.baseUrl)) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _tokenStore.accessToken;
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final isAuthEndpoint = error.requestOptions.path.startsWith('/auth/');
          final alreadyRetried = error.requestOptions.extra['retried'] == true;

          if (error.response?.statusCode == 401 && !isAuthEndpoint && !alreadyRetried) {
            final refreshed = await _refreshToken();
            if (refreshed) {
              final retryOptions = error.requestOptions..extra['retried'] = true;
              try {
                final response = await dio.fetch<dynamic>(retryOptions);
                handler.resolve(response);
                return;
              } catch (_) {
                // Fall through to the original error below.
              }
            }
          }
          handler.next(error);
        },
      ),
    );
  }

  final Dio dio;
  final SecureTokenStore _tokenStore;

  // The refresh token is single-use server-side (rotated/revoked the
  // instant it's redeemed). Any screen that fires more than one request
  // at once (nearly all of them do) means an expired access token
  // produces several simultaneous 401s — without this lock, each would
  // call /auth/refresh independently with the same refresh token; only
  // the first would succeed, and every other one would hit "refresh
  // token has been revoked or reused", fall into the catch below, and
  // clear the token store out from under the request that just
  // legitimately refreshed it, silently signing the user out mid-session.
  // Sharing one in-flight refresh across all concurrent 401s is the fix.
  Future<bool>? _refreshInFlight;

  Future<bool> _refreshToken() {
    return _refreshInFlight ??= _performRefresh().whenComplete(() => _refreshInFlight = null);
  }

  Future<bool> _performRefresh() async {
    final refreshToken = await _tokenStore.refreshToken;
    if (refreshToken == null) return false;
    try {
      final response = await Dio(BaseOptions(baseUrl: ApiConfig.baseUrl)).post<dynamic>(
        '/auth/refresh',
        data: {'refreshToken': refreshToken},
      );
      await _tokenStore.updateAccessToken(response.data['accessToken'] as String);
      await _tokenStore.updateRefreshToken(response.data['refreshToken'] as String);
      return true;
    } catch (_) {
      await _tokenStore.clear();
      return false;
    }
  }
}
