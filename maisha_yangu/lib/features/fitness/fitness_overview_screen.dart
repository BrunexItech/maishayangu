import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/fitness_providers.dart';
import 'widgets/weekly_minutes_chart.dart';

/// Fitness Overview (§4) — the real dashboard: weekly activity minutes
/// (from recorded [WorkoutSession]s only), recent plans, and quick actions.
/// Never a fabricated statistic — an empty history shows an honest empty
/// state in the chart area rather than a zeroed-out fake chart.
class FitnessOverviewScreen extends ConsumerWidget {
  const FitnessOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final weeklyAsync = ref.watch(weeklyExerciseMinutesProvider);
    final historyAsync = ref.watch(workoutHistoryProvider);
    final plansAsync = ref.watch(workoutPlansProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.fitnessOverviewTitle)),
      body: RefreshIndicator(
        onRefresh: () async => invalidateAllFitnessData(ref),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            _QuickActionsRow(),
            const SizedBox(height: AppSpacing.md),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.fitnessWeeklyActivity, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: AppSpacing.sm),
                    weeklyAsync.when(
                      data: (minutesByWeek) {
                        final total = minutesByWeek.values.fold<int>(0, (a, b) => a + b);
                        if (total == 0) {
                          return Text(l10n.fitnessNoActivityYet, style: Theme.of(context).textTheme.bodyMedium);
                        }
                        return WeeklyMinutesChart(minutesByWeek: minutesByWeek);
                      },
                      loading: () => const SizedBox(height: 60, child: Center(child: CircularProgressIndicator())),
                      error: (e, s) => Text(l10n.commonCouldNotLoad),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.card),
                onTap: () => context.push('/fitness/history'),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: historyAsync.when(
                    data: (sessions) => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(l10n.fitnessCompletedWorkouts(sessions.where((s) => s.status == 'completed').length)),
                        const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                      ],
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (e, s) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.fitnessMyPlans, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSpacing.sm),
            plansAsync.when(
              data: (plans) {
                if (plans.isEmpty) {
                  return OutlinedButton(onPressed: () => context.push('/fitness/plans'), child: Text(l10n.fitnessCreateWorkout));
                }
                return Column(
                  children: [
                    for (final plan in plans.take(3))
                      Card(
                        child: ListTile(
                          title: Text(plan.name),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.push('/fitness/plans'),
                        ),
                      ),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: 92,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _QuickActionChip(icon: Icons.play_circle_outline, label: l10n.fitnessStartWorkout, onTap: () => context.push('/fitness/plans')),
          _QuickActionChip(icon: Icons.fitness_center_outlined, label: l10n.fitnessExploreExercises, onTap: () => context.push('/fitness/exercises')),
          _QuickActionChip(icon: Icons.add_task_outlined, label: l10n.fitnessCreateWorkout, onTap: () => context.push('/fitness/plans/builder')),
          _QuickActionChip(icon: Icons.insights_outlined, label: l10n.fitnessViewProgress, onTap: () => context.push('/fitness/history')),
          _QuickActionChip(icon: Icons.fact_check_outlined, label: l10n.fitnessAssessmentTitle, onTap: () => context.push('/fitness/assessment')),
          _QuickActionChip(icon: Icons.medical_information_outlined, label: l10n.fitnessConditionRecommendationsTitle, onTap: () => context.push('/fitness/condition-recommendations')),
          _QuickActionChip(icon: Icons.notifications_outlined, label: l10n.fitnessActionReminders, onTap: () => context.push('/fitness/reminders')),
        ],
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.control),
        onTap: onTap,
        child: Container(
          width: 96,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(color: AppColors.fitnessAccent, borderRadius: BorderRadius.circular(AppRadius.control)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(height: 6),
              Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}
