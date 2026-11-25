import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import 'life_pulse_repository.dart';

final lifePulseRepositoryProvider = Provider<LifePulseRepository>(
  (ref) => LifePulseRepository(ref.watch(apiClientProvider)),
);

final lifePulseProvider = FutureProvider.autoDispose<LifePulseIndicators>(
  (ref) => ref.watch(lifePulseRepositoryProvider).getLifePulse(),
);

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
