import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import 'goals_repository.dart';

final goalsRepositoryProvider = Provider<GoalsRepository>(
  (ref) => GoalsRepository(ref.watch(apiClientProvider)),
);

final goalsListProvider = FutureProvider.autoDispose<List<Goal>>(
  (ref) => ref.watch(goalsRepositoryProvider).listGoals(),
);
