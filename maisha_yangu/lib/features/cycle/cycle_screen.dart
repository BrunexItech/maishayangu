import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import '../../app/state/app_preferences.dart';
import 'data/cycle_providers.dart';
import 'domain/cycle_prediction.dart';
import 'widgets/cycle_disclaimer_card.dart';
import 'widgets/cycle_wheel.dart';

/// §3/§4 Cycle Overview — the module's primary screen, reachable both from
/// the existing home-dashboard "Cycle" card and from the spec's required
/// Health → Women's Health hierarchy (`womens_health_screen.dart`). Entirely
/// local-only (see cycle_repository.dart) — no network call anywhere in this
/// feature. Discreet mode (§4.2, §8) renames this to a neutral "Calendar" in
/// its own app bar; the module is off by default and must be explicitly
/// turned on (§8).
class CycleScreen extends ConsumerWidget {
  const CycleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final enabled = ref.watch(cycleModuleEnabledProvider);
    final discreet = ref.watch(discreetModeProvider);
    final title = discreet ? l10n.cycleDiscreetTitle : l10n.cycleTitle;

    if (!enabled) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [colorScheme.primaryContainer, colorScheme.secondaryContainer],
                    ),
                  ),
                  child: Icon(Icons.water_drop_outlined, size: 44, color: colorScheme.primary),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.cycleOptInTitle, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.md),
              Text(l10n.cycleOptInBody, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                onPressed: () => ref.read(cycleModuleEnabledProvider.notifier).state = true,
                child: Text(l10n.cycleOptInEnable),
              ),
            ],
          ),
        ),
      );
    }

    return _CycleOverview(title: title);
  }
}

class _CycleOverview extends ConsumerWidget {
  const _CycleOverview({required this.title});
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final logsAsync = ref.watch(cycleLogsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(icon: const Icon(Icons.calendar_month_outlined), tooltip: l10n.cycleCalendarTitle, onPressed: () => context.push('/cycle/calendar')),
          IconButton(icon: const Icon(Icons.settings_outlined), tooltip: l10n.cycleSettingsTitle, onPressed: () => context.push('/cycle/settings')),
        ],
      ),
      body: logsAsync.when(
        data: (logs) => logs.isEmpty ? _FirstUseEmptyState() : _OverviewContent(logs: logs),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.commonCouldNotLoad,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(cycleLogsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }
}

/// §4.11 — the real first-use state: no fabricated stats, just the path to
/// get started.
class _FirstUseEmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: Icons.water_drop_outlined,
      message: l10n.cycleStartTrackingBody,
      action: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ElevatedButton(onPressed: () => context.push('/cycle/log'), child: Text(l10n.cycleLogMyPeriod)),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(onPressed: () => context.push('/cycle/education'), child: Text(l10n.cycleLearnAboutYourCycle)),
        ],
      ),
    );
  }
}

class _OverviewContent extends ConsumerWidget {
  const _OverviewContent({required this.logs});
  final List<dynamic> logs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final phaseInfoAsync = ref.watch(cyclePhaseInfoProvider);
    final predictionAsync = ref.watch(cyclePredictionProvider);
    final flagsAsync = ref.watch(cycleHealthFlagsProvider);
    final symptomsAsync = ref.watch(cycleAllSymptomsProvider);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: phaseInfoAsync.when(
                data: (phaseInfo) => CycleWheel(phaseInfo: phaseInfo),
                loading: () => const SizedBox(height: 220, child: Center(child: CircularProgressIndicator())),
                error: (e, s) => const SizedBox(height: 220, child: Center(child: Icon(Icons.error_outline))),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        predictionAsync.when(
          data: (prediction) => _CycleSummaryCard(logs: logs, prediction: prediction),
          loading: () => const SizedBox.shrink(),
          error: (e, s) => const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.md),
        predictionAsync.when(
          data: (prediction) => _FertilityPreviewCard(prediction: prediction),
          loading: () => const SizedBox.shrink(),
          error: (e, s) => const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(l10n.cycleQuickActions, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(child: _QuickActionTile(icon: Icons.water_drop, color: AppColors.periodIndicator, label: l10n.cycleLogPeriod, onTap: () => context.push('/cycle/log'))),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _QuickActionTile(icon: Icons.sentiment_satisfied_outlined, color: Theme.of(context).colorScheme.secondary, label: l10n.cycleTrackSymptoms, onTap: () => context.push('/cycle/symptoms'))),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(child: _QuickActionTile(icon: Icons.calendar_month, color: Theme.of(context).colorScheme.primary, label: l10n.cycleCalendarTitle, onTap: () => context.push('/cycle/calendar'))),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _QuickActionTile(icon: Icons.insights, color: AppColors.lutealPhase, label: l10n.cycleViewInsights, onTap: () => context.push('/cycle/insights'))),
          ],
        ),
        flagsAsync.when(
          data: (flags) => flags.hasAnyFlag
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.md),
                  child: CycleDisclaimerCard(icon: Icons.health_and_safety_outlined, message: l10n.cycleHealthFlagMessage),
                )
              : const SizedBox.shrink(),
          loading: () => const SizedBox.shrink(),
          error: (e, s) => const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l10n.cycleRecentActivity, style: Theme.of(context).textTheme.titleMedium),
            TextButton(onPressed: () => context.push('/cycle/history'), child: Text(l10n.cycleViewHistory)),
          ],
        ),
        symptomsAsync.when(
          data: (symptoms) => logs.isEmpty && symptoms.isEmpty
              ? Text(l10n.cycleNoRecentActivity, style: Theme.of(context).textTheme.bodySmall)
              : Column(
                  children: [
                    for (final log in logs.take(2)) _RecentActivityTile(icon: Icons.water_drop, label: l10n.cyclePeriodStarted, date: log.periodStart as DateTime),
                    for (final symptom in symptoms.take(2))
                      _RecentActivityTile(icon: Icons.sentiment_satisfied_outlined, label: symptom.symptom, date: symptom.date),
                  ],
                ),
          loading: () => const SizedBox.shrink(),
          error: (e, s) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _CycleSummaryCard extends StatelessWidget {
  const _CycleSummaryCard({required this.logs, required this.prediction});
  final List<dynamic> logs;
  final CyclePrediction prediction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lastPeriodStart = logs.first.periodStart as DateTime;
    final today = DateTime.now();
    final nextPeriodInDays = prediction.hasEnoughData
        ? prediction.nextPeriodEstimate!.difference(DateTime(today.year, today.month, today.day)).inDays
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SummaryRow(label: l10n.cycleLastRecordedPeriod, value: '${lastPeriodStart.day}/${lastPeriodStart.month}/${lastPeriodStart.year}'),
            if (prediction.hasEnoughData) ...[
              const Divider(),
              _SummaryRow(
                label: l10n.cyclePeriodExpected,
                value: '${prediction.nextPeriodEstimate!.day}/${prediction.nextPeriodEstimate!.month} (±${prediction.windowDays}d)',
              ),
              if (nextPeriodInDays != null && nextPeriodInDays >= 0) ...[
                const Divider(),
                _SummaryRow(label: l10n.cycleDaysRemaining, value: l10n.cycleNextPeriodIn('$nextPeriodInDays')),
              ],
            ] else ...[
              const Divider(),
              Text(l10n.cycleNeedMoreData, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

/// §4.7 — compact, teal-accented preview linking to the full Fertility &
/// Ovulation Estimates screen. Never claims a safe-to-avoid-pregnancy day.
class _FertilityPreviewCard extends StatelessWidget {
  const _FertilityPreviewCard({required this.prediction});
  final CyclePrediction prediction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Material(
      color: AppColors.softTeal,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: () => context.push('/cycle/fertility'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(Icons.favorite_border, color: AppColors.ovulationHighlight),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.fertilityWindowTitle, style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(
                      prediction.hasEnoughData && prediction.fertileWindowEnabled && prediction.fertileWindowStart != null
                          ? l10n.cycleFertileWindow(
                              '${prediction.fertileWindowStart!.day}/${prediction.fertileWindowStart!.month}',
                              '${prediction.fertileWindowEnd!.day}/${prediction.fertileWindowEnd!.month}',
                            )
                          : l10n.cycleNeedMoreData,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({required this.icon, required this.color, required this.label, required this.onTap});
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md, horizontal: AppSpacing.xs),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(backgroundColor: color, child: Icon(icon, color: Colors.white, size: 20)),
              const SizedBox(width: AppSpacing.sm),
              Flexible(child: Text(label, style: Theme.of(context).textTheme.labelMedium, maxLines: 2)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentActivityTile extends StatelessWidget {
  const _RecentActivityTile({required this.icon, required this.label, required this.date});
  final IconData icon;
  final String label;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(backgroundColor: colorScheme.primaryContainer, child: Icon(icon, color: colorScheme.primary, size: 18)),
      title: Text(label),
      trailing: Text('${date.day}/${date.month}/${date.year}', style: Theme.of(context).textTheme.labelSmall),
    );
  }
}
