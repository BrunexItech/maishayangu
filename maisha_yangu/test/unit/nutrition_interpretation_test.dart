import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/shopping/domain/nutrition_interpretation.dart';
import 'package:maisha_yangu/features/shopping/domain/product_provider.dart';

void main() {
  group('interpretNutrition (§25: documented FSA/Ofcom reference thresholds, never invented)', () {
    test('returns no highlights when facts are null (incomplete data)', () {
      expect(interpretNutrition(null), isEmpty);
    });

    test('flags high sodium at or above 600mg per 100g', () {
      const facts = NutritionFacts(sodiumMg: 650);
      final highlights = interpretNutrition(facts);
      expect(highlights.single.label, 'Sodium');
      expect(highlights.single.level, NutrientLevel.high);
    });

    test('flags low sodium at or below 120mg per 100g', () {
      const facts = NutritionFacts(sodiumMg: 80);
      expect(interpretNutrition(facts).single.level, NutrientLevel.low);
    });

    test('flags high sugar at or above 22.5g per 100g', () {
      const facts = NutritionFacts(sugarG: 25);
      expect(interpretNutrition(facts).single.level, NutrientLevel.high);
    });

    test('flags low fibre below 3g per 100g', () {
      const facts = NutritionFacts(fibreG: 1.2);
      expect(interpretNutrition(facts).single.level, NutrientLevel.low);
    });

    test('a mid-range value is moderate, never high or low', () {
      const facts = NutritionFacts(sugarG: 10);
      expect(interpretNutrition(facts).single.level, NutrientLevel.moderate);
    });

    test('only interprets nutrients that are actually present', () {
      const facts = NutritionFacts(sodiumMg: 650);
      final highlights = interpretNutrition(facts);
      expect(highlights, hasLength(1));
    });
  });

  group('healthAwareNotes (§25: only acts on information the user voluntarily recorded, never assumes a condition)', () {
    test('returns nothing when the user is not tracking sodium, even for a high-sodium product', () {
      const facts = NutritionFacts(sodiumMg: 900);
      expect(healthAwareNotes(facts, watchingSodium: false), isEmpty);
    });

    test('surfaces a sodium note only when both watching sodium and the product is high in it', () {
      const facts = NutritionFacts(sodiumMg: 900);
      expect(healthAwareNotes(facts, watchingSodium: true), isNotEmpty);
    });

    test('never surfaces a note for a non-high-sodium product even while watching sodium', () {
      const facts = NutritionFacts(sodiumMg: 50);
      expect(healthAwareNotes(facts, watchingSodium: true), isEmpty);
    });
  });
}
