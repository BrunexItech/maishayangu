import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import '../../../core/database/database_providers.dart';
import 'goals_local_repository.dart';
import 'goals_repository.dart';

final goalsRepositoryProvider = Provider<GoalsRepository>((ref) => GoalsRepository(ref.watch(apiClientProvider)));

final goalsLocalRepositoryProvider = Provider<GoalsLocalRepository>(
  (ref) => GoalsLocalRepository(ref.watch(appDatabaseProvider)),
);

final activeGoalsListProvider = FutureProvider.autoDispose<List<Goal>>(
  (ref) => ref.watch(goalsRepositoryProvider).listGoals(status: 'active'),
);

final allGoalsListProvider = FutureProvider.autoDispose<List<Goal>>(
  (ref) => ref.watch(goalsRepositoryProvider).listGoals(),
);

final pausedGoalsListProvider = FutureProvider.autoDispose<List<Goal>>(
  (ref) => ref.watch(goalsRepositoryProvider).listGoals(status: 'paused'),
);

final completedGoalsListProvider = FutureProvider.autoDispose<List<Goal>>(
  (ref) => ref.watch(goalsRepositoryProvider).listGoals(status: 'completed'),
);

final archivedGoalsListProvider = FutureProvider.autoDispose<List<Goal>>(
  (ref) => ref.watch(goalsRepositoryProvider).listGoals(status: 'archived'),
);

final goalProvider = FutureProvider.autoDispose.family<Goal, String>(
  (ref, id) => ref.watch(goalsRepositoryProvider).getGoal(id),
);

final goalProgressProvider = FutureProvider.autoDispose.family<GoalProgress, String>(
  (ref, id) => ref.watch(goalsRepositoryProvider).getProgress(id),
);

final goalMilestonesProvider = FutureProvider.autoDispose.family<List<GoalMilestone>, String>(
  (ref, id) => ref.watch(goalsRepositoryProvider).listMilestones(id),
);

final goalActionStepsProvider = FutureProvider.autoDispose.family<List<GoalActionStep>, String>(
  (ref, id) => ref.watch(goalsRepositoryProvider).listActionSteps(id),
);

final goalProgressUpdatesProvider = FutureProvider.autoDispose.family<List<GoalProgressUpdate>, String>(
  (ref, id) => ref.watch(goalsRepositoryProvider).listProgressUpdates(id),
);

final goalReflectionsProvider = FutureProvider.autoDispose<List<GoalReflection>>(
  (ref) => ref.watch(goalsRepositoryProvider).listReflections(),
);

final goalReflectionsForGoalProvider = FutureProvider.autoDispose.family<List<GoalReflection>, String>(
  (ref, goalId) => ref.watch(goalsRepositoryProvider).listReflections(goalId: goalId),
);

final visionBoardsProvider = FutureProvider.autoDispose<List<dynamic>>(
  (ref) => ref.watch(goalsLocalRepositoryProvider).listBoards(),
);

void invalidateAllGoalsData(WidgetRef ref) {
  ref.invalidate(activeGoalsListProvider);
  ref.invalidate(allGoalsListProvider);
  ref.invalidate(pausedGoalsListProvider);
  ref.invalidate(completedGoalsListProvider);
  ref.invalidate(archivedGoalsListProvider);
}
