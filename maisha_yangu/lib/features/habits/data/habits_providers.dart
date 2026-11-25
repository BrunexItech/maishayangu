import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import 'habits_repository.dart';

final habitsRepositoryProvider = Provider<HabitsRepository>(
  (ref) => HabitsRepository(ref.watch(apiClientProvider)),
);

final habitsListProvider = FutureProvider.autoDispose<List<Habit>>(
  (ref) => ref.watch(habitsRepositoryProvider).listHabits(),
);
