import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/health/domain/hypertension_risk.dart';

void main() {
  group('assessHypertensionRisk (§9: transparent factor count, never a fabricated probability)', () {
    test('no factors present gives the lower level and an empty factor list', () {
      final result = assessHypertensionRisk(const RiskFactorInputs(
        ageYears: 30,
        recentBpBand: 'typical',
        heightCm: 170,
        weightKg: 65,
        activityLevel: 'moderate',
      ));
      expect(result.level, RiskLevel.lower);
      expect(result.presentFactors, isEmpty);
      expect(result.incompleteData, isFalse);
    });

    test('missing BP history and missing weight/height are flagged as incomplete, not silently zero', () {
      final result = assessHypertensionRisk(const RiskFactorInputs(ageYears: 30));
      expect(result.incompleteData, isTrue);
    });

    test('age 45+ is a non-modifiable factor', () {
      final result = assessHypertensionRisk(const RiskFactorInputs(ageYears: 50, recentBpBand: 'typical', heightCm: 170, weightKg: 65));
      expect(result.presentFactors.any((f) => f.key == 'age'), isTrue);
      expect(result.nonModifiableFactors.any((f) => f.key == 'age'), isTrue);
    });

    test('a raised/high recent BP band is a modifiable factor', () {
      final result = assessHypertensionRisk(const RiskFactorInputs(ageYears: 30, recentBpBand: 'high', heightCm: 170, weightKg: 65));
      expect(result.modifiableFactors.any((f) => f.key == 'bp_history'), isTrue);
    });

    test('level escalates with factor count: 4+ factors is higher', () {
      final result = assessHypertensionRisk(const RiskFactorInputs(
        ageYears: 50, // age
        recentBpBand: 'high', // bp_history
        heightCm: 170,
        weightKg: 90, // bmi >= 25
        activityLevel: 'sedentary', // activity
        smokes: true, // smoking
      ));
      expect(result.presentFactors.length, greaterThanOrEqualTo(4));
      expect(result.level, RiskLevel.higher);
    });

    test('result never contains a numeric probability field', () {
      final result = assessHypertensionRisk(const RiskFactorInputs(ageYears: 50, recentBpBand: 'high', heightCm: 170, weightKg: 90));
      final json = result.toJson();
      expect(json.containsKey('probability'), isFalse);
      expect(json.containsKey('percent'), isFalse);
    });

    test('modifiable factors come with at least one recommended action each', () {
      final result = assessHypertensionRisk(const RiskFactorInputs(ageYears: 30, recentBpBand: 'typical', heightCm: 170, weightKg: 65, highSodiumDiet: true));
      expect(result.recommendedActions, isNotEmpty);
    });
  });
}
