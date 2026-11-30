import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import 'health_local_repository.dart';
import 'health_repository.dart';

final healthRepositoryProvider = Provider<HealthRepository>(
  (ref) => HealthRepository(ref.watch(apiClientProvider)),
);

final healthLocalRepositoryProvider = Provider<HealthLocalRepository>(
  (ref) => HealthLocalRepository(ref.watch(appDatabaseProvider)),
);

final measurementsProvider = FutureProvider.autoDispose<List<HealthMeasurement>>(
  (ref) => ref.watch(healthRepositoryProvider).listMeasurements(),
);

final bpMeasurementsProvider = FutureProvider.autoDispose<List<HealthMeasurement>>(
  (ref) => ref.watch(healthRepositoryProvider).listMeasurements(type: 'bp'),
);

final riskAssessmentsProvider = FutureProvider.autoDispose<List<HealthRiskAssessment>>(
  (ref) => ref.watch(healthLocalRepositoryProvider).listRiskAssessments(),
);

final latestRiskAssessmentProvider = FutureProvider.autoDispose<HealthRiskAssessment?>(
  (ref) => ref.watch(healthLocalRepositoryProvider).getLatestRiskAssessment(),
);

final healthActionsProvider = FutureProvider.autoDispose<List<HealthAction>>(
  (ref) => ref.watch(healthLocalRepositoryProvider).listActions(),
);

final healthPreferencesProvider = FutureProvider.autoDispose<HealthPreferencesTableData>(
  (ref) => ref.watch(healthLocalRepositoryProvider).getPreferences(),
);

/// Pulses are cached locally only (the backend has no pulse field yet — see
/// HealthRepository's doc comment); keyed by measurement id for the measurements
/// visible in the current list so the BP history/chart can show pulse without
/// an extra round trip per row.
final pulsesForMeasurementsProvider = FutureProvider.autoDispose.family<Map<String, int>, List<String>>(
  (ref, measurementIds) => ref.watch(healthLocalRepositoryProvider).getPulsesFor(measurementIds),
);

final healthTrendsProvider = FutureProvider.autoDispose<HealthTrends>(
  (ref) => ref.watch(healthRepositoryProvider).getTrends(),
);

/// Invalidates every provider whose data could change after a BP/measurement
/// write, a risk assessment, or an action-plan change — one call site
/// instead of repeating the same invalidations after every mutation.
void invalidateAllHealthData(WidgetRef ref) {
  ref.invalidate(measurementsProvider);
  ref.invalidate(bpMeasurementsProvider);
  ref.invalidate(riskAssessmentsProvider);
  ref.invalidate(latestRiskAssessmentProvider);
  ref.invalidate(healthActionsProvider);
  ref.invalidate(healthPreferencesProvider);
}
