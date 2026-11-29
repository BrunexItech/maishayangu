import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/fitness_providers.dart';
import 'domain/workout_recommendations.dart';

/// Personalized Workouts + Workout Plan list (§6/§9), combined — the
/// recommendation list and the user's own saved plans share one screen,
/// with the full builder as a separate screen for the actual editing flow.
class WorkoutPlansScreen extends ConsumerWidget {
  const WorkoutPlansScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final plansAsync = ref.watch(workoutPlansProvider);
    final profileAsync = ref.watch(fitnessProfileProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.fitnessMyPlans)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/fitness/plans/builder'),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          profileAsync.when(
            data: (profile) {
              final input = FitnessProfileInput(
                goal: profile.goal,
                activityLevel: profile.activityLevel,
                equipment: ref.read(fitnessRepositoryProvider).decodeList(profile.equipmentJson),
                location: profile.location,
                mobilityLimitations: ref.read(fitnessRepositoryProvider).decodeList(profile.mobilityLimitationsJson),
                healthLimitations: ref.read(fitnessRepositoryProvider).decodeList(profile.healthLimitationsJson),
              );
              final recommended = suggestedStarterWorkout(input);
              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.fitnessRecommendedForYou, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      if (input.needsMedicalClearanceNotice) ...[
                        const SizedBox(height: 4),
                        Text(l10n.fitnessMedicalClearanceNotice, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      for (final exercise in recommended)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.fitness_center, color: AppColors.primary),
                          title: Text(exercise.name),
                          onTap: () => context.push('/fitness/exercises/${exercise.id}'),
                        ),
                      if (profile.goal == null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        OutlinedButton(onPressed: () => context.push('/fitness/assessment'), child: Text(l10n.fitnessCompleteAssessment)),
                      ],
                    ],
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (e, s) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.fitnessMyPlans, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          plansAsync.when(
            data: (plans) {
              if (plans.isEmpty) {
                return EmptyState(
                  icon: Icons.checklist_outlined,
                  message: l10n.fitnessNoPlansYet,
                  action: FilledButton(onPressed: () => context.push('/fitness/plans/builder'), child: Text(l10n.fitnessCreateWorkout)),
                );
              }
              return Column(
                children: [
                  for (final plan in plans)
                    Card(
                      child: ListTile(
                        title: Text(plan.name),
                        subtitle: plan.goal != null ? Text(plan.goal!) : null,
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) async {
                            final repo = ref.read(fitnessRepositoryProvider);
                            if (action == 'start') {
                              final sessionId = await repo.startSession(planId: plan.id);
                              if (context.mounted) context.push('/fitness/workout/active', extra: sessionId);
                            } else if (action == 'edit') {
                              context.push('/fitness/plans/builder', extra: plan.id);
                            } else if (action == 'duplicate') {
                              await repo.duplicatePlan(plan.id);
                              invalidateAllFitnessData(ref);
                            } else if (action == 'delete') {
                              await repo.deletePlan(plan.id);
                              invalidateAllFitnessData(ref);
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(value: 'start', child: Text(l10n.fitnessStartWorkout)),
                            PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
                            PopupMenuItem(value: 'duplicate', child: Text(l10n.fitnessDuplicate)),
                            PopupMenuItem(value: 'delete', child: Text(l10n.commonDelete)),
                          ],
                        ),
                        onTap: () async {
                          final sessionId = await ref.read(fitnessRepositoryProvider).startSession(planId: plan.id);
                          if (context.mounted) context.push('/fitness/workout/active', extra: sessionId);
                        },
                      ),
                    ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) => EmptyState(
              icon: Icons.cloud_off_outlined,
              message: l10n.commonCouldNotLoad,
              action: OutlinedButton.icon(onPressed: () => ref.invalidate(workoutPlansProvider), icon: const Icon(Icons.refresh), label: Text(l10n.commonRetry)),
            ),
          ),
        ],
      ),
    );
  }
}
