import 'exercise_catalog.dart';

/// §6 "where a medical condition or symptoms may require medical clearance,
/// provide appropriate guidance" — a transparent, documented rule-based
/// filter over the bundled catalog. Conditions are self-reported by the
/// user, never inferred or diagnosed; results are exercise suggestions,
/// never a treatment plan, and always paired with a safety note pointing
/// to a health worker for actual clearance (§6: "do not overstate the
/// medical personalization of recommendations").
enum MedicalCondition { diabetes, hypertension, arthritis, asthma, pregnancy, obesity, heartCondition, backPain, jointPain }

const _excludedExerciseIdsByCondition = <MedicalCondition, List<String>>{
  MedicalCondition.pregnancy: ['leg_raise', 'jumping_jack'],
  MedicalCondition.backPain: ['leg_raise'],
  MedicalCondition.arthritis: ['jumping_jack'],
  MedicalCondition.jointPain: ['jumping_jack'],
  MedicalCondition.heartCondition: ['jumping_jack'],
  MedicalCondition.asthma: ['jumping_jack'],
};

/// Conditions where only low-impact or beginner-difficulty exercises are
/// shown at all — a conservative default, not a claim that harder
/// exercises are unsafe for everyone with the condition.
const _lowImpactOnlyConditions = {
  MedicalCondition.arthritis,
  MedicalCondition.pregnancy,
  MedicalCondition.obesity,
  MedicalCondition.heartCondition,
  MedicalCondition.asthma,
  MedicalCondition.jointPain,
};

List<Exercise> recommendExercisesForConditions(Set<MedicalCondition> conditions) {
  var candidates = List<Exercise>.from(exerciseCatalog);
  for (final condition in conditions) {
    final excluded = _excludedExerciseIdsByCondition[condition] ?? const <String>[];
    candidates = candidates.where((e) => !excluded.contains(e.id)).toList();
    if (_lowImpactOnlyConditions.contains(condition)) {
      candidates = candidates.where((e) => e.isLowImpact || e.difficulty == 'beginner').toList();
    }
  }
  return candidates;
}
