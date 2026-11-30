import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/goals_providers.dart';
import 'data/goals_repository.dart';
import 'domain/goal_categories.dart';

/// §7 — the Goals & Personal Growth landing screen: a compact summary,
/// active goals, upcoming milestones and today's action steps, all computed
/// from real records (never fabricated statistics).
class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final goalsAsync = ref.watch(activeGoalsListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.goalsTitle),
        actions: [
          IconButton(icon: const Icon(Icons.calendar_month_outlined), onPressed: () => context.push('/goals/calendar')),
          IconButton(icon: const Icon(Icons.insights_outlined), onPressed: () => context.push('/goals/insights')),
          PopupMenuButton<String>(
            onSelected: (route) => context.push('/goals/$route'),
            itemBuilder: (context) => [
              PopupMenuItem(value: 'categories', child: Text(l10n.goalsCategoriesTitle)),
              PopupMenuItem(value: 'completed', child: Text(l10n.goalsCompletedTitle)),
              PopupMenuItem(value: 'archived', child: Text(l10n.goalsArchivedTitle)),
            ],
          ),
        ],
      ),
      body: goalsAsync.when(
        data: (goals) => _OverviewBody(goals: goals),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.goalsCouldNotLoad,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(activeGoalsListProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/goals/add'),
        icon: const Icon(Icons.add),
        label: Text(l10n.goalsNewGoal),
      ),
    );
  }
}

class _OverviewBody extends ConsumerWidget {
  const _OverviewBody({required this.goals});
  final List<Goal> goals;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (goals.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(l10n.goalsOverviewTagline, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.lg),
          EmptyState(
            icon: Icons.flag_outlined,
            message: l10n.goalsNoneYet,
            action: FilledButton(onPressed: () => context.push('/goals/add'), child: Text(l10n.goalsCreateFirst)),
          ),
          const SizedBox(height: AppSpacing.md),
          _QuickActionsRow(),
        ],
      );
    }

    final completedThisMonth = goals.where((g) => g.completedAt != null && _isThisMonth(g.completedAt!)).length;

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(activeGoalsListProvider),
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(l10n.goalsOverviewTagline, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.md),
          _SummaryCard(goals: goals, completedThisMonth: completedThisMonth),
          const SizedBox(height: AppSpacing.md),
          _QuickActionsRow(),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.goalsMyActiveGoals, style: Theme.of(context).textTheme.titleMedium),
              TextButton(onPressed: () => context.push('/goals/all'), child: Text(l10n.commonViewAll)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final goal in goals.take(4)) _OverviewGoalCard(goal: goal),
        ],
      ),
    );
  }

  bool _isThisMonth(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month;
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.goals, required this.completedThisMonth});
  final List<Goal> goals;
  final int completedThisMonth;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            _StatColumn(value: '${goals.length}', label: l10n.goalsStatActive),
            _StatColumn(value: '$completedThisMonth', label: l10n.goalsStatCompletedThisMonth),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: FilledButton.icon(
            onPressed: () => context.push('/goals/add'),
            icon: const Icon(Icons.add),
            label: Text(l10n.goalsNewGoal, overflow: TextOverflow.ellipsis),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => context.push('/goals/templates'),
            icon: const Icon(Icons.auto_awesome_outlined),
            label: Text(l10n.goalsExploreTemplates, overflow: TextOverflow.ellipsis),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => context.push('/goals/vision-board'),
            icon: const Icon(Icons.auto_stories_outlined),
            label: Text(l10n.goalsMyVision, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
    );
  }
}

class _OverviewGoalCard extends ConsumerWidget {
  const _OverviewGoalCard({required this.goal});
  final Goal goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressAsync = ref.watch(goalProgressProvider(goal.id));
    final category = goalCategoryById(goal.category);

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: () => context.push('/goals/${goal.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: AppColors.goalsAccent, borderRadius: BorderRadius.circular(12)),
                    child: Icon(category?.icon ?? Icons.flag_outlined, color: AppColors.deepPurple, size: 22),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(goal.title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  if (goal.targetDate != null)
                    Text('${goal.targetDate!.day}/${goal.targetDate!.month}/${goal.targetDate!.year}', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              progressAsync.when(
                data: (progress) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      child: LinearProgressIndicator(
                        value: progress.fraction,
                        minHeight: 6,
                        backgroundColor: AppColors.borderFor(context),
                        valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('${(progress.fraction * 100).round()}%', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
                loading: () => const SizedBox(height: 6),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
