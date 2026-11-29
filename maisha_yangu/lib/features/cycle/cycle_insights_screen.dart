import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/cycle_providers.dart';
import 'widgets/cycle_trend_chart.dart';

/// §10 Cycle Insights — real statistics computed by
/// `computeCycleStatistics` from the user's own history (§10.1), with
/// actual native-drawn charts (§10.2), never fabricated numbers.
class CycleInsightsScreen extends ConsumerWidget {
  const CycleInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final statsAsync = ref.watch(cycleStatisticsProvider);
    final symptomsAsync = ref.watch(cycleAllSymptomsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.cycleViewInsights)),
      body: statsAsync.when(
        data: (stats) {
          if (!stats.hasCycleLengthData && !stats.hasPeriodDurationData) {
            return EmptyState(icon: Icons.insights_outlined, message: l10n.insightsNotEnoughCycleData);
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              if (stats.hasCycleLengthData) ...[
                _StatsRow(
                  items: [
                    (l10n.insightsAverageCycle, l10n.cycleDaysUnit(stats.averageCycleLengthDays!.toStringAsFixed(1))),
                    (l10n.insightsShortestCycle, l10n.cycleDaysUnit('${stats.shortestCycleLengthDays}')),
                    (l10n.insightsLongestCycle, l10n.cycleDaysUnit('${stats.longestCycleLengthDays}')),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.insightsCycleLengthTrend, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: AppSpacing.md),
                        CycleTrendChart(
                          values: stats.cycleLengthSeries.map((e) => e.lengthDays).toList(),
                          labels: stats.cycleLengthSeries.map((e) => '${e.periodStart.month}/${e.periodStart.day % 100}').toList(),
                          unitLabel: 'd',
                          averageValue: stats.averageCycleLengthDays,
                        ),
                        if (stats.cycleLengthVariabilityDays != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(l10n.insightsVariability(stats.cycleLengthVariabilityDays!.toStringAsFixed(1)), style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              if (stats.hasPeriodDurationData) ...[
                _StatsRow(
                  items: [
                    (l10n.insightsAveragePeriod, l10n.cycleDaysUnit(stats.averagePeriodDurationDays!.toStringAsFixed(1))),
                    (l10n.insightsShortestPeriod, l10n.cycleDaysUnit('${stats.shortestPeriodDurationDays}')),
                    (l10n.insightsLongestPeriod, l10n.cycleDaysUnit('${stats.longestPeriodDurationDays}')),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.insightsPeriodDurationTrend, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: AppSpacing.md),
                        CycleTrendChart(
                          values: stats.periodDurationSeries.map((e) => e.durationDays).toList(),
                          labels: stats.periodDurationSeries.map((e) => '${e.periodStart.month}/${e.periodStart.day % 100}').toList(),
                          unitLabel: 'd',
                          barColor: AppColors.periodIndicator,
                          averageValue: stats.averagePeriodDurationDays,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
              symptomsAsync.when(
                data: (symptoms) {
                  if (symptoms.isEmpty) return const SizedBox.shrink();
                  final counts = <String, int>{};
                  for (final s in symptoms) {
                    counts[s.symptom] = (counts[s.symptom] ?? 0) + 1;
                  }
                  final sorted = counts.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
                  final top = sorted.take(5).toList();
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.insightsSymptomPatterns, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: AppSpacing.sm),
                          for (final entry in top)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text(l10n.insightsSymptomFrequency(entry.key, '${entry.value}')),
                            ),
                        ],
                      ),
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (e, s) => const SizedBox.shrink(),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(l10n.insightsVariationNote, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.commonCouldNotLoad,
          action: OutlinedButton.icon(onPressed: () => ref.invalidate(cycleStatisticsProvider), icon: const Icon(Icons.refresh), label: Text(l10n.commonRetry)),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.items});
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final item in items)
          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  children: [
                    Text(item.$2, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    Text(item.$1, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
