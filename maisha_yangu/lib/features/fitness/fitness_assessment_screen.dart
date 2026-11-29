import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/fitness_providers.dart';

/// Fitness Assessment (§5) — concise, skippable onboarding that feeds
/// [FitnessProfileInput] for workout recommendations. Never blocks access
/// to the rest of the module.
class FitnessAssessmentScreen extends ConsumerStatefulWidget {
  const FitnessAssessmentScreen({super.key});

  @override
  ConsumerState<FitnessAssessmentScreen> createState() => _FitnessAssessmentScreenState();
}

class _FitnessAssessmentScreenState extends ConsumerState<FitnessAssessmentScreen> {
  String? _goal;
  String? _activityLevel;
  String? _experience;
  String? _location;
  final Set<String> _equipment = {};
  final Set<String> _mobilityLimitations = {};
  final Set<String> _healthLimitations = {};
  int? _minutesPerSession = 30;

  Future<void> _save() async {
    await ref.read(fitnessRepositoryProvider).saveProfile(
          goal: _goal,
          activityLevel: _activityLevel,
          experience: _experience,
          availableMinutesPerSession: _minutesPerSession,
          equipment: _equipment.toList(),
          location: _location,
          mobilityLimitations: _mobilityLimitations.toList(),
          healthLimitations: _healthLimitations.toList(),
        );
    invalidateAllFitnessData(ref);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.fitnessAssessmentTitle),
        actions: [TextButton(onPressed: () => context.pop(), child: Text(l10n.fitnessSkip))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(l10n.fitnessGoalLabel, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              for (final goal in const ['general_fitness', 'weight_management', 'strength', 'cardiovascular_fitness', 'flexibility', 'mobility', 'endurance', 'increased_daily_activity', 'beginner_fitness'])
                ChoiceChip(label: Text(_goalLabel(l10n, goal)), selected: _goal == goal, onSelected: (_) => setState(() => _goal = goal)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.fitnessActivityLevelLabel, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              ChoiceChip(label: Text(l10n.fitnessActivitySedentary), selected: _activityLevel == 'sedentary', onSelected: (_) => setState(() => _activityLevel = 'sedentary')),
              ChoiceChip(label: Text(l10n.fitnessActivityLight), selected: _activityLevel == 'light', onSelected: (_) => setState(() => _activityLevel = 'light')),
              ChoiceChip(label: Text(l10n.fitnessActivityModerate), selected: _activityLevel == 'moderate', onSelected: (_) => setState(() => _activityLevel = 'moderate')),
              ChoiceChip(label: Text(l10n.fitnessActivityActive), selected: _activityLevel == 'active', onSelected: (_) => setState(() => _activityLevel = 'active')),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.fitnessExperienceLabel, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              ChoiceChip(label: Text(l10n.fitnessExperienceBeginner), selected: _experience == 'beginner', onSelected: (_) => setState(() => _experience = 'beginner')),
              ChoiceChip(label: Text(l10n.fitnessExperienceIntermediate), selected: _experience == 'intermediate', onSelected: (_) => setState(() => _experience = 'intermediate')),
              ChoiceChip(label: Text(l10n.fitnessExperienceAdvanced), selected: _experience == 'advanced', onSelected: (_) => setState(() => _experience = 'advanced')),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.fitnessLocationLabel, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              ChoiceChip(label: Text(l10n.fitnessLocationHome), selected: _location == 'home', onSelected: (_) => setState(() => _location = 'home')),
              ChoiceChip(label: Text(l10n.fitnessLocationGym), selected: _location == 'gym', onSelected: (_) => setState(() => _location = 'gym')),
              ChoiceChip(label: Text(l10n.fitnessLocationOutdoor), selected: _location == 'outdoor', onSelected: (_) => setState(() => _location = 'outdoor')),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.fitnessAvailableTimeLabel, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              for (final minutes in const [15, 30, 45, 60])
                ChoiceChip(label: Text('$minutes min'), selected: _minutesPerSession == minutes, onSelected: (_) => setState(() => _minutesPerSession = minutes)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.fitnessMobilityLimitationsLabel, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              FilterChip(label: Text(l10n.fitnessLimitationKnees), selected: _mobilityLimitations.contains('knees'), onSelected: (v) => setState(() => v ? _mobilityLimitations.add('knees') : _mobilityLimitations.remove('knees'))),
              FilterChip(label: Text(l10n.fitnessLimitationBack), selected: _mobilityLimitations.contains('back'), onSelected: (v) => setState(() => v ? _mobilityLimitations.add('back') : _mobilityLimitations.remove('back'))),
              FilterChip(label: Text(l10n.fitnessLimitationShoulders), selected: _mobilityLimitations.contains('shoulders'), onSelected: (v) => setState(() => v ? _mobilityLimitations.add('shoulders') : _mobilityLimitations.remove('shoulders'))),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.fitnessHealthLimitationsLabel, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              FilterChip(label: Text(l10n.fitnessHealthConditionHeart), selected: _healthLimitations.contains('heart'), onSelected: (v) => setState(() => v ? _healthLimitations.add('heart') : _healthLimitations.remove('heart'))),
              FilterChip(label: Text(l10n.fitnessHealthConditionPregnancy), selected: _healthLimitations.contains('pregnancy'), onSelected: (v) => setState(() => v ? _healthLimitations.add('pregnancy') : _healthLimitations.remove('pregnancy'))),
              FilterChip(label: Text(l10n.fitnessHealthConditionOther), selected: _healthLimitations.contains('other'), onSelected: (v) => setState(() => v ? _healthLimitations.add('other') : _healthLimitations.remove('other'))),
            ],
          ),
          if (_healthLimitations.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadius.control)),
              child: Text(l10n.fitnessMedicalClearanceNotice, style: Theme.of(context).textTheme.bodySmall),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(onPressed: _save, child: Text(l10n.commonSave)),
        ],
      ),
    );
  }

  String _goalLabel(AppLocalizations l10n, String goal) => switch (goal) {
        'general_fitness' => l10n.fitnessGoalGeneral,
        'weight_management' => l10n.fitnessGoalWeightManagement,
        'strength' => l10n.fitnessGoalStrength,
        'cardiovascular_fitness' => l10n.fitnessGoalCardio,
        'flexibility' => l10n.fitnessGoalFlexibility,
        'mobility' => l10n.fitnessGoalMobility,
        'endurance' => l10n.fitnessGoalEndurance,
        'increased_daily_activity' => l10n.fitnessGoalDailyActivity,
        _ => l10n.fitnessGoalBeginner,
      };
}
