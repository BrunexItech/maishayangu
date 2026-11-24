import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_client.dart';
import 'auth_repository.dart';
import 'secure_token_store.dart';

final secureTokenStoreProvider = Provider<SecureTokenStore>((ref) => SecureTokenStore());

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient(ref.watch(secureTokenStoreProvider)));

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider), ref.watch(secureTokenStoreProvider)),
);

enum AuthStatus { loading, signedIn, signedOut }

/// Hydrated once at app start from secure storage (§14.1: offline-tolerant —
/// the app knows the user's sign-in state without a network round trip).
final authStatusProvider = FutureProvider<AuthStatus>((ref) async {
  final signedIn = await ref.watch(authRepositoryProvider).isSignedIn();
  return signedIn ? AuthStatus.signedIn : AuthStatus.signedOut;
});
