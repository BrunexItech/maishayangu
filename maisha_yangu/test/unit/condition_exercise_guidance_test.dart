import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/fitness/domain/condition_exercise_guidance.dart';
import 'package:maisha_yangu/features/fitness/domain/exercise_catalog.dart';

void main() {
  group('recommendExercisesForConditions (§6: transparent safety filter, never a diagnosis)', () {
    test('no conditions selected returns the full catalog', () {
      expect(recommendExercisesForConditions({}), hasLength(exerciseCatalog.length));
    });

    test('pregnancy excludes jumping jack and leg raise', () {
      final results = recommendExercisesForConditions({MedicalCondition.pregnancy});
      expect(results.any((e) => e.id == 'jumping_jack'), isFalse);
      expect(results.any((e) => e.id == 'leg_raise'), isFalse);
    });

    test('back pain excludes leg raise only', () {
      final results = recommendExercisesForConditions({MedicalCondition.backPain});
      expect(results.any((e) => e.id == 'leg_raise'), isFalse);
      expect(results.any((e) => e.id == 'jumping_jack'), isTrue);
    });

    test('a heart condition restricts results to low-impact or beginner exercises', () {
      final results = recommendExercisesForConditions({MedicalCondition.heartCondition});
      for (final e in results) {
        expect(e.isLowImpact || e.difficulty == 'beginner', isTrue);
      }
    });

    test('combining conditions applies every exclusion', () {
      final results = recommendExercisesForConditions({MedicalCondition.pregnancy, MedicalCondition.backPain});
      expect(results.any((e) => e.id == 'leg_raise' || e.id == 'jumping_jack'), isFalse);
    });

    test('never returns an exercise excluded for a selected condition, even if none remain', () {
      final results = recommendExercisesForConditions(MedicalCondition.values.toSet());
      expect(results.any((e) => e.id == 'jumping_jack'), isFalse);
    });
  });
}
