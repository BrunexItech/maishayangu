import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/planner_providers.dart';

/// §17 — Planner Insights, computed only from real stored tasks. No
/// fabricated productivity scores, no judgmental framing.
class PlannerInsightsScreen extends ConsumerWidget {
  const PlannerInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tasksAsync = ref.watch(allTasksProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.plannerInsightsTitle)),
      body: tasksAsync.when(
        data: (tasks) {
          if (tasks.isEmpty) {
            return Center(child: Padding(padding: const EdgeInsets.all(AppSpacing.lg), child: Text(l10n.plannerInsightsGrowWithData, textAlign: TextAlign.center)));
          }
          final now = DateTime.now();
          final weekAgo = now.subtract(const Duration(days: 7));
          final monthAgo = now.subtract(const Duration(days: 30));
          final completedThisWeek = tasks.where((t) => t.completedAt != null && t.completedAt!.isAfter(weekAgo)).length;
          final completedThisMonth = tasks.where((t) => t.completedAt != null && t.completedAt!.isAfter(monthAgo)).length;
          final overdueCount = tasks.where((t) => t.isOverdue).length;

          final byCategory = <String, int>{};
          for (final t in tasks) {
            final key = t.category ?? 'Other';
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
                      _Metric(value: '$completedThisWeek', label: l10n.plannerInsightsCompletedThisWeek),
                      _Metric(value: '$completedThisMonth', label: l10n.plannerInsightsCompletedThisMonth),
                      _Metric(value: '$overdueCount', label: l10n.plannerStatOverdue),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.plannerInsightsByCategory, style: Theme.of(context).textTheme.titleMedium),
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
                              SizedBox(width: 110, child: Text(entry.key, style: Theme.of(context).textTheme.bodySmall)),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(4),
                                  child: LinearProgressIndicator(value: entry.value / tasks.length, minHeight: 8, backgroundColor: AppColors.borderFor(context), valueColor: const AlwaysStoppedAnimation(AppColors.primary)),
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
              if (completedThisWeek > 0)
                Card(child: ListTile(leading: const Icon(Icons.check_circle_outline, color: AppColors.secondary), title: Text(l10n.plannerInsightsCompletionMessage(completedThisWeek.toString())))),
              if (overdueCount > 0)
                Card(child: ListTile(leading: const Icon(Icons.info_outline, color: AppColors.statusWarning), title: Text(l10n.plannerInsightsOverdueMessage(overdueCount.toString())))),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.plannerCouldNotLoad)),
      ),
    );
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
