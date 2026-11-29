import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/amount_input.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/life_pulse_providers.dart';
import 'data/life_pulse_repository.dart';

/// §12.2 Life Pulse. "The default MUST NOT be one opaque life score" — this
/// screen renders separate cards, each able to say for itself why it's
/// showing what it's showing, never a single combined number anywhere.
class LifePulseScreen extends ConsumerWidget {
  const LifePulseScreen({super.key});

  Future<void> _customize(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final current = {...ref.read(visibleLifePulseIndicatorsProvider)};
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.lifePulseCustomize),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final id in allLifePulseIndicatorIds)
                  CheckboxListTile(
                    title: Text(_titleFor(l10n, id)),
                    value: current.contains(id),
                    onChanged: (checked) => setState(() {
                      if (checked ?? false) {
                        current.add(id);
                      } else {
                        current.remove(id);
                      }
                      ref.read(visibleLifePulseIndicatorsProvider.notifier).state = {...current};
                    }),
                  ),
              ],
            ),
          ),
          actions: [FilledButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonSave))],
        ),
      ),
    );
  }

  String _titleFor(AppLocalizations l10n, String id) {
    switch (id) {
      case 'financeTrackingConsistency':
        return l10n.lifePulseFinanceTitle;
      case 'healthLoggingConsistency':
        return l10n.lifePulseHealthTitle;
      case 'sleepRegularity':
        return l10n.lifePulseSleepTitle;
      case 'movementConsistency':
        return l10n.lifePulseMovementTitle;
      case 'habitCompletionTrend':
        return l10n.lifePulseHabitsTitle;
      case 'nextGoalMilestone':
        return l10n.lifePulseGoalTitle;
      default:
        return l10n.lifePulseReflectionTitle;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lifePulseAsync = ref.watch(lifePulseProvider);
    final visible = ref.watch(visibleLifePulseIndicatorsProvider);
    final insightAsync = ref.watch(sleepSpendingInsightProvider);
    final insightDismissed = ref.watch(sleepSpendingInsightDismissedProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.lifePulseTitle),
        actions: [IconButton(icon: const Icon(Icons.tune), tooltip: l10n.lifePulseCustomize, onPressed: () => _customize(context, ref))],
      ),
      body: lifePulseAsync.when(
        data: (data) => ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text(l10n.lifePulseIntro, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.md),
            if (!insightDismissed)
              insightAsync.when(
                data: (insight) => insight.hasPattern
                    ? _SleepSpendingInsightCard(
                        insight: insight,
                        l10n: l10n,
                        onDismiss: () => ref.read(sleepSpendingInsightDismissedProvider.notifier).state = true,
                      )
                    : const SizedBox.shrink(),
                loading: () => const SizedBox.shrink(),
                error: (error, stackTrace) => const SizedBox.shrink(),
              ),
            if (visible.contains('financeTrackingConsistency'))
              _PercentCard(title: l10n.lifePulseFinanceTitle, icon: Icons.account_balance_wallet_outlined, indicator: data.financeTrackingConsistency, l10n: l10n),
            if (visible.contains('healthLoggingConsistency'))
              _PercentCard(title: l10n.lifePulseHealthTitle, icon: Icons.monitor_heart_outlined, indicator: data.healthLoggingConsistency, l10n: l10n),
            if (visible.contains('sleepRegularity')) _SleepCard(indicator: data.sleepRegularity, l10n: l10n),
            if (visible.contains('movementConsistency'))
              _PercentCard(title: l10n.lifePulseMovementTitle, icon: Icons.directions_walk, indicator: data.movementConsistency, l10n: l10n),
            if (visible.contains('habitCompletionTrend')) _HabitsCard(indicator: data.habitCompletionTrend, l10n: l10n),
            if (visible.contains('nextGoalMilestone')) _GoalCard(indicator: data.nextGoalMilestone, l10n: l10n),
            if (visible.contains('reflectionFrequency')) _ReflectionCard(indicator: data.reflectionFrequency, l10n: l10n),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.lifePulseCouldNotLoad,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(lifePulseProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }
}

class _IndicatorCard extends StatelessWidget {
  const _IndicatorCard({required this.title, required this.icon, required this.body});
  final String title;
  final IconData icon;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [Icon(icon), const SizedBox(width: AppSpacing.sm), Text(title, style: Theme.of(context).textTheme.titleMedium)]),
            const SizedBox(height: AppSpacing.sm),
            body,
          ],
        ),
      ),
    );
  }
}

class _PercentCard extends StatelessWidget {
  const _PercentCard({required this.title, required this.icon, required this.indicator, required this.l10n});
  final String title;
  final IconData icon;
  final PercentIndicator indicator;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return _IndicatorCard(
      title: title,
      icon: icon,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LinearProgressIndicator(value: indicator.percent / 100),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.lifePulseLoggedDaysExplain(indicator.loggedDays, indicator.totalDays)),
        ],
      ),
    );
  }
}

class _SleepCard extends StatelessWidget {
  const _SleepCard({required this.indicator, required this.l10n});
  final SleepRegularityIndicator indicator;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return _IndicatorCard(
      title: l10n.lifePulseSleepTitle,
      icon: Icons.bedtime_outlined,
      body: Text(
        !indicator.hasEnoughData
            ? l10n.lifePulseNotEnoughData
            : indicator.label == 'regular'
                ? l10n.lifePulseSleepRegular(indicator.nights)
                : l10n.lifePulseSleepVariable(indicator.nights),
      ),
    );
  }
}

class _HabitsCard extends StatelessWidget {
  const _HabitsCard({required this.indicator, required this.l10n});
  final HabitCompletionIndicator indicator;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return _IndicatorCard(
      title: l10n.lifePulseHabitsTitle,
      icon: Icons.checklist_outlined,
      body: !indicator.hasEnoughData
          ? Text(l10n.lifePulseNotEnoughData)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(value: (indicator.percent ?? 0) / 100),
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.lifePulseHabitsExplain(indicator.done, indicator.done + indicator.skipped)),
              ],
            ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.indicator, required this.l10n});
  final NextGoalMilestoneIndicator indicator;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final body = !indicator.hasEnoughData
        ? Text(l10n.lifePulseGoalNone)
        : Text(
            indicator.milestoneTitle != null
                ? l10n.lifePulseGoalWithMilestone(indicator.goalTitle!, indicator.milestoneTitle!)
                : indicator.goalTitle!,
          );
    return _IndicatorCard(title: l10n.lifePulseGoalTitle, icon: Icons.flag_outlined, body: body);
  }
}

class _ReflectionCard extends StatelessWidget {
  const _ReflectionCard({required this.indicator, required this.l10n});
  final ReflectionFrequencyIndicator indicator;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return _IndicatorCard(
      title: l10n.lifePulseReflectionTitle,
      icon: Icons.self_improvement_outlined,
      body: Text(l10n.lifePulseReflectionExplain(indicator.count)),
    );
  }
}

/// §12.3: shown only when [SleepSpendingInsight.hasPattern] is true — the
/// backend already enforces the minimum-data gate and the notable-
/// difference threshold, so this widget's only job is rendering the
/// co-occurrence framing, the date range, and the dismiss control.
class _SleepSpendingInsightCard extends StatefulWidget {
  const _SleepSpendingInsightCard({required this.insight, required this.l10n, required this.onDismiss});
  final SleepSpendingInsight insight;
  final AppLocalizations l10n;
  final VoidCallback onDismiss;

  @override
  State<_SleepSpendingInsightCard> createState() => _SleepSpendingInsightCardState();
}

class _SleepSpendingInsightCardState extends State<_SleepSpendingInsightCard> {
  bool _showWhy = false;

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final insight = widget.insight;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_graph),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(l10n.lifePulseInsightTitle, style: Theme.of(context).textTheme.titleMedium)),
                IconButton(icon: const Icon(Icons.close), tooltip: l10n.lifePulseInsightDismiss, onPressed: widget.onDismiss),
              ],
            ),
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
