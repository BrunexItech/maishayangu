import 'package:flutter/material.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';

/// Health Education (§8) — concise, evidence-based topics. Each topic is a
/// {title, body} pair, so adding a future topic is a one-line addition to
/// [_topics], not a new screen; this is the "extensible architecture for
/// future topics" the spec asks for.
class HealthEducationScreen extends StatelessWidget {
  const HealthEducationScreen({super.key});

  List<({String title, String body})> _topics(AppLocalizations l10n) => [
        (title: l10n.healthEducationBpBasics, body: l10n.healthEducationBpBasicsBody),
        (title: l10n.healthEducationRiskFactors, body: l10n.healthEducationRiskFactorsBody),
        (title: l10n.healthEducationSodium, body: l10n.healthEducationSodiumBody),
        (title: l10n.healthEducationActivity, body: l10n.healthEducationActivityBody),
        (title: l10n.healthEducationStress, body: l10n.healthEducationStressBody),
        (title: l10n.healthEducationMeasurement, body: l10n.healthEducationMeasurementBody),
        (title: l10n.healthEducationScreening, body: l10n.healthEducationScreeningBody),
      ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final topics = _topics(l10n);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthEducationTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            color: AppColors.statusNegative.withValues(alpha: 0.06),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.emergency_outlined, color: AppColors.statusNegative),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.healthEducationWhenToSeekCare, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(l10n.healthEducationWhenToSeekCareBody, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final topic in topics)
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
              child: ExpansionTile(title: Text(topic.title), children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.md),
                  child: Align(alignment: Alignment.centerLeft, child: Text(topic.body)),
                ),
              ]),
            ),
        ],
      ),
    );
  }
}
