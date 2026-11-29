import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../wellness/data/wellness_providers.dart';
import 'fitness_repository.dart';

final fitnessRepositoryProvider = Provider<FitnessRepository>(
  (ref) => FitnessRepository(ref.watch(appDatabaseProvider), ref.watch(wellnessRepositoryProvider)),
);

final fitnessProfileProvider = FutureProvider.autoDispose<FitnessProfileTableData>(
  (ref) => ref.watch(fitnessRepositoryProvider).getProfile(),
);

final workoutPlansProvider = FutureProvider.autoDispose<List<WorkoutPlan>>(
  (ref) => ref.watch(fitnessRepositoryProvider).listPlans(),
);

final planExercisesProvider = FutureProvider.autoDispose.family<List<WorkoutPlanExercise>, String>(
  (ref, planId) => ref.watch(fitnessRepositoryProvider).listPlanExercises(planId),
);

final workoutHistoryProvider = FutureProvider.autoDispose<List<WorkoutSession>>(
  (ref) => ref.watch(fitnessRepositoryProvider).listSessionHistory(),
);

final weeklyExerciseMinutesProvider = FutureProvider.autoDispose<Map<DateTime, int>>(
  (ref) => ref.watch(fitnessRepositoryProvider).weeklyExerciseMinutes(),
);

void invalidateAllFitnessData(WidgetRef ref) {
  ref.invalidate(fitnessProfileProvider);
  ref.invalidate(workoutPlansProvider);
  ref.invalidate(workoutHistoryProvider);
  ref.invalidate(weeklyExerciseMinutesProvider);
}
