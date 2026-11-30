import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/goals_providers.dart';
import 'data/goals_repository.dart';
import 'domain/goal_categories.dart';
import 'domain/goal_enums.dart';

/// §11 — comprehensive Goal Details: header, progress, milestone summary,
/// action plan preview, and goal actions (edit/pause/resume/archive/delete).
class GoalDetailsScreen extends ConsumerWidget {
  const GoalDetailsScreen({super.key, required this.goalId});
  final String goalId;

  Future<void> _setStatus(WidgetRef ref, GoalStatus status) async {
    await ref.read(goalsRepositoryProvider).updateGoal(goalId, status: status);
    ref.invalidate(goalProvider(goalId));
    invalidateAllGoalsData(ref);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.goalsDeleteConfirmTitle),
        content: Text(l10n.goalsDeleteConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonDelete)),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(goalsRepositoryProvider).deleteGoal(goalId);
      invalidateAllGoalsData(ref);
      if (context.mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final goalAsync = ref.watch(goalProvider(goalId));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.goalsDetailsTitle),
        actions: [
          goalAsync.maybeWhen(
            data: (goal) => IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () => context.push('/goals/$goalId/reminders', extra: {'title': goal.title}),
            ),
            orElse: () => const SizedBox.shrink(),
          ),
          goalAsync.maybeWhen(
            data: (goal) => IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => context.push('/goals/$goalId/edit', extra: goal)),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: goalAsync.when(
        data: (goal) => _DetailsBody(goal: goal, onSetStatus: (s) => _setStatus(ref, s), onDelete: () => _confirmDelete(context, ref)),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.goalsCouldNotLoad,
          action: OutlinedButton.icon(onPressed: () => ref.invalidate(goalProvider(goalId)), icon: const Icon(Icons.refresh), label: Text(l10n.commonRetry)),
        ),
      ),
    );
  }
}

class _DetailsBody extends ConsumerWidget {
  const _DetailsBody({required this.goal, required this.onSetStatus, required this.onDelete});
  final Goal goal;
  final ValueChanged<GoalStatus> onSetStatus;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final category = goalCategoryById(goal.category);
    final progressAsync = ref.watch(goalProgressProvider(goal.id));
    final milestonesAsync = ref.watch(goalMilestonesProvider(goal.id));
    final stepsAsync = ref.watch(goalActionStepsProvider(goal.id));

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(goalProgressProvider(goal.id));
        ref.invalidate(goalMilestonesProvider(goal.id));
        ref.invalidate(goalActionStepsProvider(goal.id));
      },
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: AppColors.goalsAccent, borderRadius: BorderRadius.circular(14)),
                child: Icon(category?.icon ?? Icons.flag_outlined, color: AppColors.deepPurple, size: 26),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                    Text(category?.label ?? l10n.goalsCategoryOther, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          if (goal.description != null && goal.description!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(goal.description!),
          ],
          if (goal.reason != null && goal.reason!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Card(
              color: AppColors.lavenderTint,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Row(
                  children: [
                    const Icon(Icons.favorite_outline, size: 18, color: AppColors.deepPurple),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(child: Text(goal.reason!, style: Theme.of(context).textTheme.bodySmall)),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          progressAsync.when(
            data: (progress) => _ProgressCard(goal: goal, progress: progress),
            loading: () => const SizedBox(height: 80, child: Center(child: CircularProgressIndicator())),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.md),
          if (goal.status != GoalStatus.completed)
            FilledButton.icon(
              onPressed: () => context.push('/goals/${goal.id}/progress-update', extra: goal),
              icon: const Icon(Icons.trending_up),
              label: Text(l10n.goalsUpdateProgress),
            ),
          const SizedBox(height: AppSpacing.lg),
          _SectionHeader(
            title: l10n.goalsMilestonesTitle,
            action: () => context.push('/goals/${goal.id}/milestones'),
          ),
          milestonesAsync.when(
            data: (milestones) {
              if (milestones.isEmpty) {
                return _InlineEmpty(message: l10n.goalsNoMilestonesYet, actionLabel: l10n.goalsAddMilestone, onTap: () => context.push('/goals/${goal.id}/milestones'));
              }
              final completed = milestones.where((m) => m.completed).length;
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.flag_circle_outlined, color: AppColors.secondary),
                  title: Text(l10n.goalsMilestonesSummary(completed.toString(), milestones.length.toString())),
                  onTap: () => context.push('/goals/${goal.id}/milestones'),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.lg),
          _SectionHeader(
            title: l10n.goalsActionPlanTitle,
            action: () => context.push('/goals/${goal.id}/action-plan'),
          ),
          stepsAsync.when(
            data: (steps) {
              if (steps.isEmpty) {
                return _InlineEmpty(message: l10n.goalsNoActionStepsYet, actionLabel: l10n.goalsAddActionStep, onTap: () => context.push('/goals/${goal.id}/action-plan'));
              }
              final completed = steps.where((s) => s.completed).length;
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.checklist_outlined, color: AppColors.primary),
                  title: Text(l10n.goalsActionPlanSummary(completed.toString(), steps.length.toString())),
                  onTap: () => context.push('/goals/${goal.id}/action-plan'),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: ListTile(
              leading: const Icon(Icons.edit_note_outlined),
              title: Text(l10n.goalsReflectOnThisGoal),
              onTap: () => context.push('/goals/journal', extra: {'goalId': goal.id}),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.goalsActionsTitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (goal.status == GoalStatus.active) OutlinedButton(onPressed: () => onSetStatus(GoalStatus.paused), child: Text(l10n.goalsPause)),
              if (goal.status == GoalStatus.paused) OutlinedButton(onPressed: () => onSetStatus(GoalStatus.active), child: Text(l10n.goalsResume)),
              if (goal.status != GoalStatus.completed) OutlinedButton(onPressed: () => onSetStatus(GoalStatus.completed), child: Text(l10n.goalsMarkComplete)),
              if (goal.status != GoalStatus.archived) OutlinedButton(onPressed: () => onSetStatus(GoalStatus.archived), child: Text(l10n.goalsArchive)),
              OutlinedButton(
                onPressed: onDelete,
                style: OutlinedButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                child: Text(l10n.commonDelete),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.goal, required this.progress});
  final Goal goal;
  final GoalProgress progress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (progress.method == 'completion')
              Text(goal.status == GoalStatus.completed ? l10n.goalsCompletionDone : l10n.goalsCompletionNotYet, style: Theme.of(context).textTheme.titleMedium)
            else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${(progress.fraction * 100).round()}%', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
                  if (goal.targetValue != null)
                    Text(
                      '${goal.currentValue ?? goal.startingValue ?? 0} / ${goal.targetValue} ${goal.unit ?? ''}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.control),
                child: LinearProgressIndicator(
                  value: progress.fraction,
                  minHeight: 10,
                  backgroundColor: AppColors.borderFor(context),
                  valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.goalsProgressVia((progress.fraction * 100).round().toString(), progress.method), style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.action});
  final String title;
  final VoidCallback action;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        TextButton(onPressed: action, child: Text(l10n.commonViewAll)),
      ],
    );
  }
}

class _InlineEmpty extends StatelessWidget {
  const _InlineEmpty({required this.message, required this.actionLabel, required this.onTap});
  final String message;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Expanded(child: Text(message, style: Theme.of(context).textTheme.bodySmall)),
            TextButton(onPressed: onTap, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}
