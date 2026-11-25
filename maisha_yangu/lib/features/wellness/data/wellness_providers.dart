import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import 'wellness_repository.dart';

final wellnessRepositoryProvider = Provider<WellnessRepository>(
  (ref) => WellnessRepository(ref.watch(apiClientProvider)),
);

final hydrationTotalTodayProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(wellnessRepositoryProvider).getHydrationTotalToday(),
);
