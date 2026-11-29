import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/fitness_providers.dart';
import 'widgets/weekly_minutes_chart.dart';

/// Workout History + Fitness Progress (§12), combined — progress charts
/// and the underlying session list are the same recorded data at two
/// granularities.
class WorkoutHistoryScreen extends ConsumerWidget {
  const WorkoutHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final historyAsync = ref.watch(workoutHistoryProvider);
    final weeklyAsync = ref.watch(weeklyExerciseMinutesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.fitnessProgressTitle)),
      body: historyAsync.when(
        data: (sessions) {
          final completed = sessions.where((s) => s.status == 'completed').toList();
          if (completed.isEmpty) {
            return EmptyState(icon: Icons.history_outlined, message: l10n.fitnessNoHistoryYet);
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              weeklyAsync.when(
                data: (minutesByWeek) => Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.fitnessWeeklyActivity, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: AppSpacing.sm),
                        WeeklyMinutesChart(minutesByWeek: minutesByWeek),
                      ],
                    ),
                  ),
                ),
                loading: () => const SizedBox.shrink(),
                error: (e, s) => const SizedBox.shrink(),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(l10n.fitnessWorkoutHistoryTitle, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: AppSpacing.sm),
              for (final session in completed)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.check_circle_outline, color: AppColors.secondary),
                    title: Text('${session.startedAt.day}/${session.startedAt.month}/${session.startedAt.year}'),
                    subtitle: Text('${(session.durationSeconds ?? 0) ~/ 60} min'),
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.commonCouldNotLoad,
          action: OutlinedButton.icon(onPressed: () => ref.invalidate(workoutHistoryProvider), icon: const Icon(Icons.refresh), label: Text(l10n.commonRetry)),
        ),
      ),
    );
  }
}
