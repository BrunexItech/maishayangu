import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/health_providers.dart';
import 'domain/hypertension_risk.dart';

/// §9: "allow comparing assessments over time" and "never silently alter
/// historical assessments" — every past assessment is shown as recorded,
/// tagged with the model version it was computed under.
class RiskAssessmentHistoryScreen extends ConsumerWidget {
  const RiskAssessmentHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final assessmentsAsync = ref.watch(riskAssessmentsProvider);
    final localRepo = ref.watch(healthLocalRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthRiskHistoryTitle)),
      body: assessmentsAsync.when(
        data: (rows) {
          if (rows.isEmpty) {
            return EmptyState(icon: Icons.fact_check_outlined, message: l10n.healthRiskNoAssessmentsYet);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: rows.length,
            itemBuilder: (context, index) {
              final row = rows[index];
              final result = localRepo.decodeResult(row);
              final label = switch (result.level) {
                RiskLevel.lower => l10n.healthRiskLevelLower,
                RiskLevel.moderate => l10n.healthRiskLevelModerate,
                RiskLevel.higher => l10n.healthRiskLevelHigher,
              };
              return Card(
                child: ListTile(
                  title: Text(label),
                  subtitle: Text('${row.assessmentDate.day}/${row.assessmentDate.month}/${row.assessmentDate.year} · v${row.assessmentVersion}'),
                  trailing: Text('${result.presentFactors.length}'),
                  onTap: () => context.push('/health/risk-assessment/results', extra: row.id),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.commonCouldNotLoad,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(riskAssessmentsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }
}
