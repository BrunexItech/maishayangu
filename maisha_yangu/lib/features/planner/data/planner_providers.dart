import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import '../../../core/database/database_providers.dart';
import 'planner_local_repository.dart';
import 'planner_repository.dart';

final plannerRepositoryProvider = Provider<PlannerRepository>((ref) => PlannerRepository(ref.watch(apiClientProvider)));

final plannerLocalRepositoryProvider = Provider<PlannerLocalRepository>(
  (ref) => PlannerLocalRepository(ref.watch(appDatabaseProvider)),
);

final todayTasksProvider = FutureProvider.autoDispose<List<PlannerTask>>((ref) {
  final now = DateTime.now();
  final startOfDay = DateTime(now.year, now.month, now.day);
  final endOfDay = startOfDay.add(const Duration(days: 1));
  return ref.watch(plannerRepositoryProvider).listTasks(from: startOfDay, to: endOfDay);
});

final overdueTasksProvider = FutureProvider.autoDispose<List<PlannerTask>>(
  (ref) => ref.watch(plannerRepositoryProvider).listTasks(overdue: true),
);

final allTasksProvider = FutureProvider.autoDispose<List<PlannerTask>>(
  (ref) => ref.watch(plannerRepositoryProvider).listTasks(),
);

final taskProvider = FutureProvider.autoDispose.family<PlannerTask, String>(
  (ref, id) => ref.watch(plannerRepositoryProvider).getTask(id),
);

final checklistItemsProvider = FutureProvider.autoDispose.family<List<ChecklistItem>, String>(
  (ref, taskId) => ref.watch(plannerRepositoryProvider).listChecklistItems(taskId),
);

final upcomingEventsProvider = FutureProvider.autoDispose<List<PlannerEvent>>((ref) {
  final now = DateTime.now();
  return ref.watch(plannerRepositoryProvider).listEvents(from: now, to: now.add(const Duration(days: 30)));
});

final eventsInRangeProvider = FutureProvider.autoDispose.family<List<PlannerEvent>, ({DateTime from, DateTime to})>(
  (ref, range) => ref.watch(plannerRepositoryProvider).listEvents(from: range.from, to: range.to),
);

final timeBlocksForDateProvider = FutureProvider.autoDispose.family<List<TimeBlock>, DateTime>(
  (ref, date) => ref.watch(plannerRepositoryProvider).listTimeBlocks(date: date),
);

final dailyPlanProvider = FutureProvider.autoDispose.family<DailyPlan, DateTime>(
  (ref, date) => ref.watch(plannerRepositoryProvider).getDailyPlan(date),
);

final weeklyReviewProvider = FutureProvider.autoDispose.family<WeeklyReview, DateTime>(
  (ref, weekStart) => ref.watch(plannerRepositoryProvider).getWeeklyReview(weekStart),
);

void invalidateAllPlannerData(WidgetRef ref) {
  ref.invalidate(todayTasksProvider);
  ref.invalidate(overdueTasksProvider);
  ref.invalidate(allTasksProvider);
  ref.invalidate(upcomingEventsProvider);
}
