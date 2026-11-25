import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import 'life_pulse_repository.dart';

final lifePulseRepositoryProvider = Provider<LifePulseRepository>(
  (ref) => LifePulseRepository(ref.watch(apiClientProvider)),
);

final lifePulseProvider = FutureProvider.autoDispose<LifePulseIndicators>(
  (ref) => ref.watch(lifePulseRepositoryProvider).getLifePulse(),
);

final sleepSpendingInsightProvider = FutureProvider.autoDispose<SleepSpendingInsight>(
  (ref) => ref.watch(lifePulseRepositoryProvider).getSleepVsSpendingInsight(),
);

/// §12.3: "[insights] can be dismissed or turned off." Not yet persisted
/// across app restarts — same simplification as every other toggle in
/// app/state/app_preferences.dart.
final sleepSpendingInsightDismissedProvider = StateProvider<bool>((ref) => false);

/// §12.2: "the user picks which indicators appear" and "the feature can be
/// hidden" — not yet persisted across app restarts, same simplification as
/// discreetModeProvider/cycleModuleEnabledProvider in app/state/
/// app_preferences.dart.
const allLifePulseIndicatorIds = [
  'financeTrackingConsistency',
  'healthLoggingConsistency',
  'sleepRegularity',
  'movementConsistency',
  'habitCompletionTrend',
  'nextGoalMilestone',
  'reflectionFrequency',
];

final visibleLifePulseIndicatorsProvider = StateProvider<Set<String>>((ref) => {...allLifePulseIndicatorIds});
