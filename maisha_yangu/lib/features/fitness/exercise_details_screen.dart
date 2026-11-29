import 'package:flutter/material.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'domain/exercise_catalog.dart';
import 'widgets/exercise_demonstration.dart';

/// Exercise Details + Demonstration (§8), combined — the demonstration is
/// this screen's main content, not a separate page.
class ExerciseDetailsScreen extends StatelessWidget {
  const ExerciseDetailsScreen({super.key, required this.exerciseId});
  final String exerciseId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final exercise = findExercise(exerciseId);
    if (exercise == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.fitnessExerciseLibraryTitle)),
        body: EmptyState(icon: Icons.fitness_center_outlined, message: l10n.fitnessExerciseNotFound),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(exercise.name)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ExerciseDemonstration(exercise: exercise),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              Chip(label: Text(exercise.difficulty)),
              if (exercise.defaultReps != null) Chip(label: Text('${exercise.defaultReps} ${l10n.fitnessReps}')),
              if (exercise.defaultDurationSeconds != null) Chip(label: Text('${exercise.defaultDurationSeconds}s')),
              Chip(label: Text('${l10n.fitnessRest}: ${exercise.defaultRestSeconds}s')),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          _Section(title: l10n.fitnessStartingPosition, body: exercise.startingPosition),
          _Section(title: l10n.fitnessInstructions, body: exercise.instructions),
          _Section(title: l10n.fitnessBreathingGuidance, body: exercise.breathingGuidance),
          _SectionList(title: l10n.fitnessCommonMistakes, items: exercise.commonMistakes),
          _SectionList(title: l10n.fitnessModifications, items: exercise.modifications),
          Container(
            margin: const EdgeInsets.only(top: AppSpacing.sm),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(color: AppColors.statusNegative.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(AppRadius.card)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.shield_outlined, color: AppColors.statusNegative),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(exercise.safetyGuidance, style: Theme.of(context).textTheme.bodySmall)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(body),
        ],
      ),
    );
  }
}

class _SectionList extends StatelessWidget {
  const _SectionList({required this.title, required this.items});
  final String title;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [const Text('• '), Expanded(child: Text(item))],
              ),
            ),
        ],
      ),
    );
  }
}
