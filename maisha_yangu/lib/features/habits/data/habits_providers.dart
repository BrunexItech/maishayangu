import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import '../../../core/database/database_providers.dart';
import 'habits_local_repository.dart';
import 'habits_repository.dart';
import 'routines_repository.dart';

final habitsRepositoryProvider = Provider<HabitsRepository>(
  (ref) => HabitsRepository(ref.watch(apiClientProvider)),
);

final routinesRepositoryProvider = Provider<RoutinesRepository>(
  (ref) => RoutinesRepository(ref.watch(apiClientProvider)),
);

final habitsLocalRepositoryProvider = Provider<HabitsLocalRepository>(
  (ref) => HabitsLocalRepository(ref.watch(appDatabaseProvider)),
);

final habitsListProvider = FutureProvider.autoDispose<List<Habit>>(
  (ref) => ref.watch(habitsRepositoryProvider).listHabits(),
);

final archivedHabitsListProvider = FutureProvider.autoDispose<List<Habit>>(
  (ref) => ref.watch(habitsRepositoryProvider).listHabits(status: 'archived'),
);

final habitProvider = FutureProvider.autoDispose.family<Habit, String>(
  (ref, id) => ref.watch(habitsRepositoryProvider).getHabit(id),
);

final habitStreakProvider = FutureProvider.autoDispose.family<StreakInfo, String>(
  (ref, id) => ref.watch(habitsRepositoryProvider).getStreak(id),
);

final habitLogsProvider = FutureProvider.autoDispose.family<List<HabitLog>, String>(
  (ref, id) => ref.watch(habitsRepositoryProvider).listHabitLogs(id),
);

final routinesListProvider = FutureProvider.autoDispose<List<Routine>>(
  (ref) => ref.watch(routinesRepositoryProvider).listRoutines(),
);

final routineProvider = FutureProvider.autoDispose.family<Routine, String>(
  (ref, id) => ref.watch(routinesRepositoryProvider).getRoutine(id),
);

/// Invalidates every provider whose data could change after a habit/routine
/// write — one call site instead of repeating the same invalidations after
/// every mutation (same pattern as every other module here).
void invalidateAllHabitsData(WidgetRef ref) {
  ref.invalidate(habitsListProvider);
  ref.invalidate(archivedHabitsListProvider);
  ref.invalidate(routinesListProvider);
}
