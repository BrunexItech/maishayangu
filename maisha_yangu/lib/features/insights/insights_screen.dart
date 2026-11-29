import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/amount_input.dart';
import '../../app/shared_widgets/empty_state.dart';
import '../life_pulse/data/life_pulse_providers.dart';
import '../life_pulse/data/life_pulse_repository.dart';

/// §12.3. Cross-module insights need 3+ weeks of data in both modules and at
/// least 6 paired data points before anything is shown (spec rule). This
/// screen surfaces the one cross-module insight the backend already
/// computes (sleep vs. spending) — the honest "not enough data yet" panel
/// below is the real state when that threshold hasn't been met, not a
/// permanent placeholder.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final insightAsync = ref.watch(sleepSpendingInsightProvider);

    return SafeArea(
      child: insightAsync.when(
        data: (insight) => insight.hasPattern
            ? ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [_SleepSpendingCard(insight: insight, l10n: l10n)],
              )
            : EmptyState(
                icon: Icons.query_stats_outlined,
                message: l10n.insightsNotEnoughData,
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            EmptyState(icon: Icons.query_stats_outlined, message: l10n.insightsNotEnoughData),
      ),
    );
  }
}

class _SleepSpendingCard extends StatefulWidget {
  const _SleepSpendingCard({required this.insight, required this.l10n});
  final SleepSpendingInsight insight;
  final AppLocalizations l10n;

  @override
  State<_SleepSpendingCard> createState() => _SleepSpendingCardState();
}

class _SleepSpendingCardState extends State<_SleepSpendingCard> {
  bool _showWhy = false;

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final insight = widget.insight;
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(backgroundColor: colorScheme.secondaryContainer, child: Icon(Icons.auto_graph, color: colorScheme.secondary)),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.lifePulseInsightTitle,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.lifePulseInsightSleepSpending(
                formatMinorAsKsh(insight.shortSleepAvgMinor!),
                insight.percentHigher!,
                formatMinorAsKsh(insight.normalSleepAvgMinor!),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.lifePulseInsightCoOccurrenceNote, style: Theme.of(context).textTheme.labelSmall),
            TextButton(
              onPressed: () => setState(() => _showWhy = !_showWhy),
              child: Text(l10n.lifePulseInsightWhy),
            ),
            if (_showWhy)
              Text(
                l10n.lifePulseInsightDateRange(
                  insight.pairedDays,
                  '${insight.earliestDate!.day}/${insight.earliestDate!.month}/${insight.earliestDate!.year}',
                  '${insight.latestDate!.day}/${insight.latestDate!.month}/${insight.latestDate!.year}',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}
