import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/fitness/domain/exercise_catalog.dart';
import 'package:maisha_yangu/features/fitness/domain/workout_recommendations.dart';

void main() {
  group('recommendExercises (§6: never fabricate a match score, just filter)', () {
    test('filters to equipment-free exercises when no equipment is available', () {
      const input = FitnessProfileInput(equipment: [], location: 'home');
      final results = recommendExercises(input);
      expect(results, isNotEmpty);
      expect(results.every((e) => e.isEquipmentFree), isTrue);
    });

    test('excludes leg-heavy, non-low-impact exercises when knees are a mobility limitation', () {
      const input = FitnessProfileInput(mobilityLimitations: ['knees']);
      final results = recommendExercises(input, limit: exerciseCatalog.length);
      for (final e in results) {
        expect(e.muscleGroups.contains('legs') && !e.isLowImpact, isFalse);
      }
    });

    test('a cardio goal prefers cardio-categorized exercises when any exist', () {
      const input = FitnessProfileInput(goal: 'cardiovascular_fitness');
      final results = recommendExercises(input);
      expect(results.any((e) => e.categories.contains(ExerciseCategory.cardio)), isTrue);
    });

    test('never returns an empty list even with unusual inputs', () {
      const input = FitnessProfileInput(goal: 'strength', activityLevel: 'sedentary', mobilityLimitations: ['knees', 'back']);
      expect(recommendExercises(input), isNotEmpty);
    });

    test('needsMedicalClearanceNotice is true only when a health limitation was given', () {
      expect(const FitnessProfileInput().needsMedicalClearanceNotice, isFalse);
      expect(const FitnessProfileInput(healthLimitations: ['heart']).needsMedicalClearanceNotice, isTrue);
    });
  });

  group('suggestedStarterWorkout', () {
    test('includes a warm-up and cool-down exercise alongside the main set', () {
      const input = FitnessProfileInput();
      final workout = suggestedStarterWorkout(input);
      expect(workout.any((e) => e.categories.contains(ExerciseCategory.warmUp)), isTrue);
      expect(workout.any((e) => e.categories.contains(ExerciseCategory.coolDown)), isTrue);
    });
  });
}
