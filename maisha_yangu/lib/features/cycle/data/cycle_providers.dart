import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_providers.dart';
import '../domain/cycle_prediction.dart';
import 'cycle_repository.dart';

final cycleRepositoryProvider = Provider<CycleRepository>(
  (ref) => CycleRepository(ref.watch(appDatabaseProvider)),
);

final cycleLogsProvider = FutureProvider.autoDispose((ref) => ref.watch(cycleRepositoryProvider).listCycleLogs());

final cyclePredictionProvider = FutureProvider.autoDispose<CyclePrediction>(
  (ref) => ref.watch(cycleRepositoryProvider).getPrediction(),
);

final cycleHealthFlagsProvider = FutureProvider.autoDispose<CycleHealthFlags>(
  (ref) => ref.watch(cycleRepositoryProvider).getHealthFlags(),
);
