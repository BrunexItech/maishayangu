import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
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

final cycleStatisticsProvider = FutureProvider.autoDispose<CycleStatistics>(
  (ref) => ref.watch(cycleRepositoryProvider).getCycleStatistics(),
);

final cyclePhaseInfoProvider = FutureProvider.autoDispose<CyclePhaseInfo?>(
  (ref) => ref.watch(cycleRepositoryProvider).getCyclePhaseInfo(),
);

final cyclePreferencesProvider = FutureProvider.autoDispose<CyclePreferencesTableData>(
  (ref) => ref.watch(cycleRepositoryProvider).getPreferences(),
);

final cycleAllSymptomsProvider = FutureProvider.autoDispose<List<CycleSymptom>>(
  (ref) => ref.watch(cycleRepositoryProvider).listAllSymptoms(),
);

/// A single family provider keyed by the selected calendar date, used by the
/// Daily Cycle Details / Cycle Calendar screens (§6.5/§7) so each date's
/// symptoms and check-in load independently and cache per date.
final cycleSymptomsForDateProvider =
    FutureProvider.autoDispose.family<List<CycleSymptom>, DateTime>(
  (ref, date) => ref.watch(cycleRepositoryProvider).listSymptomsForDate(date),
);

final cycleCheckInForDateProvider = FutureProvider.autoDispose.family<CycleCheckIn?, DateTime>(
  (ref, date) => ref.watch(cycleRepositoryProvider).getCheckInForDate(date),
);

final cycleDailyFlowsProvider = FutureProvider.autoDispose.family<List<CycleDailyFlow>, String>(
  (ref, cycleLogId) => ref.watch(cycleRepositoryProvider).listDailyFlows(cycleLogId),
);

/// Invalidates every provider whose data could change after any cycle
/// write (a new/edited/deleted period, symptom, flow entry or check-in) —
/// one call site instead of repeating the same list of invalidations after
/// every mutation (§3's "dependent screens update correctly" acceptance
/// criterion, §11.5/§17.4).
void invalidateAllCycleData(WidgetRef ref) {
  ref.invalidate(cycleLogsProvider);
  ref.invalidate(cyclePredictionProvider);
  ref.invalidate(cycleHealthFlagsProvider);
  ref.invalidate(cycleStatisticsProvider);
  ref.invalidate(cyclePhaseInfoProvider);
  ref.invalidate(cycleAllSymptomsProvider);
}
