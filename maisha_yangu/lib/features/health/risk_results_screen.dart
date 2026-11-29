import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../core/database/app_database.dart';
import 'data/health_providers.dart';
import 'domain/hypertension_risk.dart';

/// Risk Assessment Results + Health Risk Factors (§6/§7) — combined since
/// the factor breakdown is the results screen's main content, not a
/// separate page. Shows: level (never a percentage), present factors split
/// into modifiable/non-modifiable, recommended actions, screening
/// suggestion, and a meaningful (non-decorative) factor-count visual.
class RiskResultsScreen extends ConsumerWidget {
  const RiskResultsScreen({super.key, required this.assessmentId});
  final String assessmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthRiskResultsTitle)),
      body: FutureBuilder<List<HealthRiskAssessment>>(
        future: ref.watch(healthLocalRepositoryProvider).listRiskAssessments(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final row = snapshot.data!.where((r) => r.id == assessmentId).firstOrNull ?? snapshot.data!.first;
          final localRepo = ref.watch(healthLocalRepositoryProvider);
          final result = localRepo.decodeResult(row);
          return _ResultsBody(result: result, assessmentDate: row.assessmentDate);
        },
      ),
    );
  }
}

class _ResultsBody extends ConsumerWidget {
  const _ResultsBody({required this.result, required this.assessmentDate});
  final RiskAssessmentResult result;
  final DateTime assessmentDate;

  Color _levelColor() => switch (result.level) {
        RiskLevel.lower => AppColors.secondary,
        RiskLevel.moderate => Colors.orange,
        RiskLevel.higher => AppColors.statusNegative,
      };

  String _levelLabel(AppLocalizations l10n) => switch (result.level) {
        RiskLevel.lower => l10n.healthRiskLevelLower,
        RiskLevel.moderate => l10n.healthRiskLevelModerate,
        RiskLevel.higher => l10n.healthRiskLevelHigher,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final color = _levelColor();
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Card(
          color: color.withValues(alpha: 0.08),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              children: [
                _FactorCountVisual(count: result.presentFactors.length, color: color),
                const SizedBox(height: AppSpacing.sm),
                Text(_levelLabel(l10n), style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color, fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.healthRiskLevelDisclaimer, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
        if (result.incompleteData) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadius.control)),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.orange),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(l10n.healthRiskIncompleteDataNotice, style: Theme.of(context).textTheme.bodySmall)),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.healthRiskPresentFactors, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: AppSpacing.sm),
        if (result.presentFactors.isEmpty)
          Text(l10n.healthRiskNoFactors)
        else ...[
          if (result.modifiableFactors.isNotEmpty) ...[
            Text(l10n.healthRiskModifiableFactors, style: Theme.of(context).textTheme.labelLarge),
            for (final f in result.modifiableFactors) _FactorChip(label: f.label, modifiable: true),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (result.nonModifiableFactors.isNotEmpty) ...[
            Text(l10n.healthRiskNonModifiableFactors, style: Theme.of(context).textTheme.labelLarge),
            for (final f in result.nonModifiableFactors) _FactorChip(label: f.label, modifiable: false),
          ],
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.healthRiskScreeningRecommendation, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: AppSpacing.xs),
        Text(result.screeningRecommendation),
        if (result.recommendedActions.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.healthRiskRecommendedActions, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          for (final action in result.recommendedActions)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle_outline, size: 18, color: AppColors.primary),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: Text(action)),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: () async {
              final repo = ref.read(healthLocalRepositoryProvider);
              for (final action in result.recommendedActions) {
                await repo.createAction(actionType: 'from_risk_assessment', title: action, frequency: 'weekly');
              }
              invalidateAllHealthData(ref);
              if (context.mounted) context.push('/health/action-plan');
            },
            child: Text(l10n.healthRiskAddToActionPlan),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        TextButton(onPressed: () => context.pushReplacement('/health/risk-assessment'), child: Text(l10n.healthRiskRetake)),
      ],
    );
  }
}

/// A real, non-decorative visual: filled segments equal the number of
/// present factors out of the model's total tracked factor count.
class _FactorCountVisual extends StatelessWidget {
  const _FactorCountVisual({required this.count, required this.color});
  final int count;
  final Color color;
  static const _totalTracked = 11;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < _totalTracked; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1.5),
            child: Container(
              width: 10,
              height: 28,
              decoration: BoxDecoration(
                color: i < count ? color : color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
      ],
    );
  }
}

class _FactorChip extends StatelessWidget {
  const _FactorChip({required this.label, required this.modifiable});
  final String label;
  final bool modifiable;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(modifiable ? Icons.autorenew : Icons.lock_outline, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text(label)),
        ],
      ),
    );
  }
}
