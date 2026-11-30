import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import '../../core/database/app_database.dart';
import 'data/health_providers.dart';
import 'data/health_repository.dart';
import 'domain/bp_thresholds.dart';
import 'domain/hypertension_risk.dart';
import 'widgets/bp_line_chart.dart';

/// Health Home → Health Overview — the real dashboard §4 asks for: latest
/// BP, a BP trend chart, weight/BMI, the latest risk assessment's level,
/// action-plan progress and navigation into the rest of the module. Every
/// figure comes from [measurementsProvider]/[latestRiskAssessmentProvider]/
/// [healthActionsProvider] — nothing here is a hardcoded or invented stat.
class HealthOverviewScreen extends ConsumerWidget {
  const HealthOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final measurementsAsync = ref.watch(measurementsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.healthOverviewTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.female_outlined),
            tooltip: l10n.womensHealthTitle,
            onPressed: () => context.push('/health/womens-health'),
          ),
          IconButton(
            icon: const Icon(Icons.medication_outlined),
            tooltip: l10n.medicationTitle,
            onPressed: () => context.push('/medication'),
          ),
        ],
      ),
      body: measurementsAsync.when(
        data: (measurements) => _OverviewBody(measurements: measurements),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.healthCouldNotLoad,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(measurementsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }
}

class _OverviewBody extends ConsumerWidget {
  const _OverviewBody({required this.measurements});
  final List<HealthMeasurement> measurements;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bpReadings = measurements.where((m) => m.type == 'bp').toList()
      ..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
    final weightReadings = measurements.where((m) => m.type == 'weight').toList()
      ..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
    final latestRiskAsync = ref.watch(latestRiskAssessmentProvider);
    final actionsAsync = ref.watch(healthActionsProvider);
    final localRepo = ref.watch(healthLocalRepositoryProvider);

    return RefreshIndicator(
      onRefresh: () async {
        invalidateAllHealthData(ref);
      },
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _QuickActionsRow(),
          const SizedBox(height: AppSpacing.md),
          _SectionCard(
            title: l10n.healthOverviewLatestBp,
            onTap: () => context.push('/health/bp'),
            child: bpReadings.isEmpty
                ? Text(l10n.healthOverviewNoBpYet, style: Theme.of(context).textTheme.bodyMedium)
                : _LatestBpTile(measurement: bpReadings.first),
          ),
          if (bpReadings.length >= 2) ...[
            const SizedBox(height: AppSpacing.md),
            _SectionCard(
              title: l10n.healthOverviewBpTrend,
              onTap: () => context.push('/health/bp'),
              child: BpLineChart(
                points: bpReadings.reversed
                    .map((m) => BpChartPoint(
                          date: m.measuredAt,
                          systolic: (m.valueJson['systolic'] as num).toInt(),
                          diastolic: (m.valueJson['diastolic'] as num).toInt(),
                        ))
                    .toList(),
              ),
            ),
          ],
          if (weightReadings.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            FutureBuilder(
              future: localRepo.getPreferences(),
              builder: (context, snapshot) {
                final heightCm = snapshot.data?.heightCm;
                final weightKg = (weightReadings.first.valueJson['value'] as num).toDouble();
                final bmi = (heightCm != null && heightCm > 0) ? weightKg / ((heightCm / 100) * (heightCm / 100)) : null;
                return _SectionCard(
                  title: l10n.healthOverviewWeightBmi,
                  child: Text(
                    bmi != null ? '${weightKg.toStringAsFixed(1)} kg · BMI ${bmi.toStringAsFixed(1)}' : '${weightKg.toStringAsFixed(1)} kg',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          latestRiskAsync.when(
            data: (latest) => _SectionCard(
              title: l10n.healthActionRiskAssessment,
              onTap: () => context.push('/health/risk-assessment'),
              child: latest == null
                  ? Text(l10n.healthRiskNoAssessmentsYet, style: Theme.of(context).textTheme.bodyMedium)
                  : _RiskSummaryTile(assessment: latest),
            ),
            loading: () => const SizedBox.shrink(),
            error: (e, s) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.md),
          actionsAsync.when(
            data: (actions) => _SectionCard(
              title: l10n.healthOverviewActionPlanProgress,
              onTap: () => context.push('/health/action-plan'),
              child: actions.isEmpty
                  ? Text(l10n.healthActionPlanEmpty, style: Theme.of(context).textTheme.bodyMedium)
                  : Text('${actions.length} active action${actions.length == 1 ? '' : 's'}', style: Theme.of(context).textTheme.titleMedium),
            ),
            loading: () => const SizedBox.shrink(),
            error: (e, s) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.md),
          _SectionCard(title: l10n.healthEducationTitle, onTap: () => context.push('/health/education'), child: const SizedBox.shrink()),
        ],
      ),
    );
  }
}

class _LatestBpTile extends StatelessWidget {
  const _LatestBpTile({required this.measurement});
  final HealthMeasurement measurement;

  @override
  Widget build(BuildContext context) {
    final systolic = (measurement.valueJson['systolic'] as num).toInt();
    final diastolic = (measurement.valueJson['diastolic'] as num).toInt();
    final classification = classifyBloodPressure(systolic, diastolic);
    final color = classification.band == BpBand.high
        ? AppColors.statusNegative
        : classification.band == BpBand.raised
            ? Colors.orange
            : AppColors.secondary;
    return Row(
      children: [
        Text('$systolic/$diastolic', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(width: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(AppRadius.control)),
          child: Text(classification.band.name, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color)),
        ),
      ],
    );
  }
}

class _RiskSummaryTile extends ConsumerWidget {
  const _RiskSummaryTile({required this.assessment});
  final HealthRiskAssessment assessment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final result = ref.watch(healthLocalRepositoryProvider).decodeResult(assessment);
    final label = switch (result.level) {
      RiskLevel.lower => l10n.healthRiskLevelLower,
      RiskLevel.moderate => l10n.healthRiskLevelModerate,
      RiskLevel.higher => l10n.healthRiskLevelHigher,
    };
    return Text(label, style: Theme.of(context).textTheme.titleMedium);
  }
}

class _QuickActionsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: 92,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _QuickActionChip(icon: Icons.favorite_outline, label: l10n.healthActionRecordBp, onTap: () => context.push('/health/bp/record')),
          _QuickActionChip(icon: Icons.fact_check_outlined, label: l10n.healthActionRiskAssessment, onTap: () => context.push('/health/risk-assessment')),
          _QuickActionChip(icon: Icons.checklist_outlined, label: l10n.healthActionPlanCard, onTap: () => context.push('/health/action-plan')),
          _QuickActionChip(icon: Icons.menu_book_outlined, label: l10n.healthActionEducationCard, onTap: () => context.push('/health/education')),
          _QuickActionChip(icon: Icons.monitor_heart_outlined, label: l10n.healthActionMeasurements, onTap: () => context.push('/health/measurements')),
          _QuickActionChip(icon: Icons.show_chart_outlined, label: l10n.healthActionTrends, onTap: () => context.push('/health/trends')),
          _QuickActionChip(icon: Icons.notifications_outlined, label: l10n.healthActionReminders, onTap: () => context.push('/health/reminders')),
        ],
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.control),
        onTap: onTap,
        child: Container(
          width: 96,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.softLavender,
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.primary),
              const SizedBox(height: 6),
              Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child, this.onTap});
  final String title;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  if (onTap != null) const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              child,
            ],
          ),
        ),
      ),
    );
  }
}
