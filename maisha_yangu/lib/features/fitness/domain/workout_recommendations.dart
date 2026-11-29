import 'exercise_catalog.dart';

/// §6 Workout Recommendations — filters the bundled catalog by goal,
/// equipment, location and known limitations. Deliberately simple and
/// transparent (no scoring model, no fabricated "match percentage"): §6
/// explicitly warns not to overstate the medical personalization of
/// recommendations.
class FitnessProfileInput {
  const FitnessProfileInput({
    this.goal,
    this.activityLevel,
    this.equipment = const [],
    this.location,
    this.mobilityLimitations = const [],
    this.healthLimitations = const [],
  });

  final String? goal;
  final String? activityLevel;
  final List<String> equipment;
  final String? location;
  final List<String> mobilityLimitations;
  final List<String> healthLimitations;

  /// §6: "where a medical condition or symptoms may require medical
  /// clearance, provide appropriate guidance" — never silently filtered
  /// out, always surfaced to the user.
  bool get needsMedicalClearanceNotice => healthLimitations.isNotEmpty;
}

List<Exercise> recommendExercises(FitnessProfileInput input, {int limit = 8}) {
  var candidates = List<Exercise>.from(exerciseCatalog);

  if (input.mobilityLimitations.contains('knees')) {
    candidates = candidates.where((e) => !e.muscleGroups.contains('legs') || e.isLowImpact).toList();
  }
  if (input.mobilityLimitations.contains('back')) {
    candidates = candidates.where((e) => e.id != 'leg_raise').toList();
  }
  if (input.location == 'home' || input.equipment.isEmpty) {
    candidates = candidates.where((e) => e.isEquipmentFree).toList();
  }
  if (input.activityLevel == 'sedentary') {
    candidates = candidates.where((e) => e.difficulty != 'advanced').toList();
  }

  if (input.goal != null) {
    final goalCategory = switch (input.goal) {
      'cardiovascular_fitness' || 'increased_daily_activity' => ExerciseCategory.cardio,
      'strength' => ExerciseCategory.strength,
      'flexibility' => ExerciseCategory.flexibility,
      'mobility' => ExerciseCategory.mobility,
      'beginner_fitness' => ExerciseCategory.beginner,
      _ => null,
    };
    if (goalCategory != null) {
      final matching = candidates.where((e) => e.categories.contains(goalCategory)).toList();
      if (matching.isNotEmpty) candidates = matching;
    }
  }

  if (candidates.isEmpty) candidates = exerciseCatalog.where((e) => e.isEquipmentFree).toList();
  return candidates.take(limit).toList();
}

/// §9 Workout Plan Builder convenience: a short, goal-appropriate starter
/// plan a user can accept as-is or edit, rather than starting from a blank
/// list — still built entirely from recommendExercises, nothing hardcoded
/// per-goal beyond the category filter above.
List<Exercise> suggestedStarterWorkout(FitnessProfileInput input) {
  final warmUp = exerciseCatalog.where((e) => e.categories.contains(ExerciseCategory.warmUp)).take(1);
  final main = recommendExercises(input, limit: 4);
  final coolDown = exerciseCatalog.where((e) => e.categories.contains(ExerciseCategory.coolDown)).take(1);
  return [...warmUp, ...main.where((e) => !warmUp.contains(e)), ...coolDown];
}
