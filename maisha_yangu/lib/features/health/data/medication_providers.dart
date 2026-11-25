import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import 'medication_repository.dart';

final medicationRepositoryProvider = Provider<MedicationRepository>(
  (ref) => MedicationRepository(ref.watch(apiClientProvider)),
);

final medicationsListProvider = FutureProvider.autoDispose<List<Medication>>(
  (ref) => ref.watch(medicationRepositoryProvider).listMedications(),
);

final appointmentsListProvider = FutureProvider.autoDispose<List<Appointment>>(
  (ref) => ref.watch(medicationRepositoryProvider).listAppointments(),
);
