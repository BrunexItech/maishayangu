import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import 'privacy_repository.dart';

final privacyRepositoryProvider = Provider<PrivacyRepository>(
  (ref) => PrivacyRepository(ref.watch(apiClientProvider)),
);

final consentListProvider = FutureProvider.autoDispose<List<ConsentRecord>>(
  (ref) => ref.watch(privacyRepositoryProvider).listConsent(),
);
