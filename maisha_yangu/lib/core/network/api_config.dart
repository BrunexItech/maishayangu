/// §14.1: the client holds only a public API URL, never a secret. Overridable
/// at build time with `--dart-define=API_BASE_URL=...` for staging/production;
/// defaults to the Android emulator's host-loopback address for local dev
/// against `backend/` running on the developer's machine (`10.0.2.2` reaches
/// the host's `localhost` from inside the Android emulator).
class ApiConfig {
  ApiConfig._();

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
}
