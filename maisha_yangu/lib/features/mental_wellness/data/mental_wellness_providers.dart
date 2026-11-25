import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import '../../maisha_ai/data/ai_repository.dart' show CrisisResource;
import 'mental_wellness_repository.dart';

final mentalWellnessRepositoryProvider = Provider<MentalWellnessRepository>(
  (ref) => MentalWellnessRepository(ref.watch(apiClientProvider)),
);

final moodLogsProvider = FutureProvider.autoDispose<List<MoodLog>>(
  (ref) => ref.watch(mentalWellnessRepositoryProvider).listMoodLogs(),
);

final journalEntriesProvider = FutureProvider.autoDispose<List<JournalEntry>>(
  (ref) => ref.watch(mentalWellnessRepositoryProvider).listJournalEntries(),
);

final crisisResourcesProvider = FutureProvider.autoDispose<List<CrisisResource>>(
  (ref) => ref.watch(mentalWellnessRepositoryProvider).getCrisisResources(),
);
