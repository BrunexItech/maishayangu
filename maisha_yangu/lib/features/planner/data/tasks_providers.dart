import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import 'tasks_repository.dart';

final tasksRepositoryProvider = Provider<TasksRepository>(
  (ref) => TasksRepository(ref.watch(apiClientProvider)),
);

final tasksListProvider = FutureProvider.autoDispose<List<PlannerTask>>(
  (ref) => ref.watch(tasksRepositoryProvider).listTasks(),
);
