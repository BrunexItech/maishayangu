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

  Future<bool> _refreshToken() async {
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
