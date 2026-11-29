import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'domain/condition_exercise_guidance.dart';
import 'domain/exercise_catalog.dart';

/// §6: the user names a condition they have and gets a filtered, safety-
/// aware exercise suggestion list — never a diagnosis, never a numeric
/// "match", and never a substitute for a health worker's clearance. That
/// disclaimer is shown before and after results, not just once.
class ConditionRecommendationsScreen extends StatefulWidget {
  const ConditionRecommendationsScreen({super.key});

  @override
  State<ConditionRecommendationsScreen> createState() => _ConditionRecommendationsScreenState();
}

class _ConditionRecommendationsScreenState extends State<ConditionRecommendationsScreen> {
  final Set<MedicalCondition> _selected = {};
  bool _showResults = false;

  String _label(AppLocalizations l10n, MedicalCondition c) => switch (c) {
        MedicalCondition.diabetes => l10n.fitnessConditionDiabetes,
        MedicalCondition.hypertension => l10n.fitnessConditionHypertension,
        MedicalCondition.arthritis => l10n.fitnessConditionArthritis,
        MedicalCondition.asthma => l10n.fitnessConditionAsthma,
        MedicalCondition.pregnancy => l10n.fitnessConditionPregnancy,
        MedicalCondition.obesity => l10n.fitnessConditionObesity,
        MedicalCondition.heartCondition => l10n.fitnessConditionHeart,
        MedicalCondition.backPain => l10n.fitnessConditionBackPain,
        MedicalCondition.jointPain => l10n.fitnessConditionJointPain,
      };

  String _safetyNote(AppLocalizations l10n, MedicalCondition c) => switch (c) {
        MedicalCondition.diabetes => l10n.fitnessConditionNoteDiabetes,
        MedicalCondition.hypertension => l10n.fitnessConditionNoteHypertension,
        MedicalCondition.arthritis => l10n.fitnessConditionNoteArthritis,
        MedicalCondition.asthma => l10n.fitnessConditionNoteAsthma,
        MedicalCondition.pregnancy => l10n.fitnessConditionNotePregnancy,
        MedicalCondition.obesity => l10n.fitnessConditionNoteObesity,
        MedicalCondition.heartCondition => l10n.fitnessConditionNoteHeart,
        MedicalCondition.backPain => l10n.fitnessConditionNoteBackPain,
        MedicalCondition.jointPain => l10n.fitnessConditionNoteJointPain,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final results = _showResults ? recommendExercisesForConditions(_selected) : const <Exercise>[];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.fitnessConditionRecommendationsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(color: AppColors.softLavender, borderRadius: BorderRadius.circular(AppRadius.card)),
            child: Text(l10n.fitnessConditionDisclaimer, style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.fitnessConditionPrompt, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final condition in MedicalCondition.values)
                FilterChip(
                  label: Text(_label(l10n, condition)),
                  selected: _selected.contains(condition),
                  onSelected: (v) => setState(() {
                    v ? _selected.add(condition) : _selected.remove(condition);
                    _showResults = false;
                  }),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _selected.isEmpty ? null : () => setState(() => _showResults = true),
            child: Text(l10n.fitnessConditionGetRecommendations),
          ),
          if (_showResults) ...[
            const SizedBox(height: AppSpacing.lg),
            for (final condition in _selected)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadius.control)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline, color: Colors.orange, size: 18),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(child: Text(_safetyNote(l10n, condition), style: Theme.of(context).textTheme.bodySmall)),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.fitnessConditionSuggestedExercises, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSpacing.sm),
            if (results.isEmpty)
              Text(l10n.fitnessConditionNoSafeMatches)
            else
              for (final exercise in results)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.fitness_center, color: AppColors.primary),
                    title: Text(exercise.name),
                    subtitle: Text('${exercise.difficulty} · ${exercise.muscleGroups.join(', ')}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/fitness/exercises/${exercise.id}'),
                  ),
                ),
          ],
        ],
      ),
    );
  }
}
