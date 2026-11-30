import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/goals_providers.dart';
import 'domain/goal_categories.dart';
import 'domain/goal_enums.dart';

/// §20 — Goal Insights, computed only from real stored records. No
/// fabricated predictions, no "you're failing" framing.
class GoalInsightsScreen extends ConsumerWidget {
  const GoalInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final allGoalsAsync = ref.watch(allGoalsListProvider);
    final completedAsync = ref.watch(completedGoalsListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsInsightsTitle)),
      body: allGoalsAsync.when(
        data: (allGoals) => completedAsync.when(
          data: (completed) {
            if (allGoals.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(l10n.goalsInsightsGrowWithData, textAlign: TextAlign.center),
                ),
              );
            }
            final active = allGoals.where((g) => g.status == GoalStatus.active).length;
            final completionRate = allGoals.isEmpty ? 0.0 : completed.length / allGoals.length;

            final byCategory = <String, int>{};
            for (final g in allGoals) {
              final key = g.category ?? 'other';
              byCategory[key] = (byCategory[key] ?? 0) + 1;
            }

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _Metric(value: '${allGoals.length}', label: l10n.goalsInsightsTotalGoals),
                        _Metric(value: '$active', label: l10n.goalsStatActive),
                        _Metric(value: '${completed.length}', label: l10n.goalsStatCompleted),
                        _Metric(value: '${(completionRate * 100).round()}%', label: l10n.goalsInsightsCompletionRate),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(l10n.goalsInsightsByCategory, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      children: [
                        for (final entry in byCategory.entries)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                SizedBox(width: 110, child: Text(goalCategoryById(entry.key)?.label ?? entry.key, style: Theme.of(context).textTheme.bodySmall)),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: entry.value / allGoals.length,
                                      minHeight: 8,
                                      backgroundColor: AppColors.borderFor(context),
                                      valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Text('${entry.value}'),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (completed.isNotEmpty)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.emoji_events_outlined, color: AppColors.secondary),
                      title: Text(l10n.goalsInsightsCompletedThisMonth(completed.where((g) => g.completedAt != null && _isThisMonth(g.completedAt!)).length.toString())),
                    ),
                  ),
                if (allGoals.any((g) => g.status == GoalStatus.active))
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.trending_up, color: AppColors.primary),
                      title: Text(l10n.goalsInsightsActiveThisWeek(active.toString())),
                    ),
                  ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => Center(child: Text(l10n.goalsCouldNotLoad)),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.goalsCouldNotLoad)),
      ),
    );
  }

  bool _isThisMonth(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month;
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary)),
        Text(label, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
      ],
    );
  }
}
