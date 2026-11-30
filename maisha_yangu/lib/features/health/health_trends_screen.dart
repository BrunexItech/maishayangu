import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/health_providers.dart';
import 'data/health_repository.dart';

/// Health Intelligence / Trend Detection. Extends the §7.1 bp/glucose
/// "3+ high readings across 2+ days" trend rule (backend/thresholds.ts) to
/// weight/sleep/activity/mood as purely descriptive direction-over-time —
/// never a score, never a diagnosis. hasEnoughData is shown honestly as
/// "not enough data yet" rather than guessed.
class HealthTrendsScreen extends ConsumerWidget {
  const HealthTrendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final trendsAsync = ref.watch(healthTrendsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthTrendsTitle)),
      body: SafeArea(
        child: trendsAsync.when(
          data: (trends) => ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(l10n.healthTrendsIntro, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.healthTrendsBanded, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.sm),
                      for (final banded in trends.banded) _BandedTrendRow(trend: banded),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _DescriptiveTrendCard(title: l10n.healthTrendsWeight, trend: trends.weight, unit: 'kg'),
              _DescriptiveTrendCard(title: l10n.healthTrendsSleep, trend: trends.sleepDurationMinutes, unit: 'min'),
              _DescriptiveTrendCard(title: l10n.healthTrendsActivity, trend: trends.activityMinutes, unit: 'min'),
              _DescriptiveTrendCard(title: l10n.healthTrendsMood, trend: trends.mood, unit: '/5'),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => Center(child: Text(l10n.healthTrendsNotEnoughData)),
        ),
      ),
    );
  }
}

class _BandedTrendRow extends StatelessWidget {
  const _BandedTrendRow({required this.trend});
  final BandedTrend trend;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = switch (trend.metric) {
      'bp' => 'Blood pressure',
      'glucose' => 'Glucose',
      'spo2' => 'SpO2',
      'temperature' => 'Temperature',
      _ => trend.metric,
    };
    final color = !trend.hasEnoughData
        ? Theme.of(context).colorScheme.outline
        : trend.flagged
            ? AppColors.statusWarning
            : AppColors.statusPositive;
    final subtitle = !trend.hasEnoughData
        ? l10n.healthTrendsNotEnoughData
        : trend.flagged
            ? l10n.healthTrendsBandedFlagged
            : l10n.healthTrendsBandedOk;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(Icons.circle, size: 10, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.bodyMedium),
                Text(subtitle, style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DescriptiveTrendCard extends StatelessWidget {
  const _DescriptiveTrendCard({required this.title, required this.trend, required this.unit});
  final String title;
  final DescriptiveTrend trend;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleSmall),
                  if (trend.hasEnoughData)
                    Text(
                      '${trend.recentAverage?.toStringAsFixed(1)}$unit (was ${trend.priorAverage?.toStringAsFixed(1)}$unit)',
                      style: Theme.of(context).textTheme.labelSmall,
                    )
                  else
                    Text(l10n.healthTrendsNotEnoughData, style: Theme.of(context).textTheme.labelSmall),
                ],
              ),
            ),
            if (trend.hasEnoughData) _DirectionBadge(direction: trend.direction!),
          ],
        ),
      ),
    );
  }
}

class _DirectionBadge extends StatelessWidget {
  const _DirectionBadge({required this.direction});
  final String direction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (icon, color, label) = switch (direction) {
      'increasing' => (Icons.trending_up, AppColors.statusWarning, l10n.healthTrendsDirectionIncreasing),
      'decreasing' => (Icons.trending_down, AppColors.statusWarning, l10n.healthTrendsDirectionDecreasing),
      _ => (Icons.trending_flat, AppColors.statusPositive, l10n.healthTrendsDirectionStable),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(AppRadius.control)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color)),
        ],
      ),
    );
  }
}
