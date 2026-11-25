import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import 'health_repository.dart';

final healthRepositoryProvider = Provider<HealthRepository>(
  (ref) => HealthRepository(ref.watch(apiClientProvider)),
);

final measurementsProvider = FutureProvider.autoDispose<List<HealthMeasurement>>(
  (ref) => ref.watch(healthRepositoryProvider).listMeasurements(),
);
