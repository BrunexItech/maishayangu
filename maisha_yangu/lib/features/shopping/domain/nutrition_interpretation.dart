import 'product_provider.dart';

/// §25 Nutritional interpretation — thresholds are the UK FSA / Ofcom
/// "traffic light" per-100g reference values (a widely published, publicly
/// documented standard, not invented here): sugar high >=22.5g, saturated
/// fat high >=5g, sodium high >=600mg (≈1.5g salt), fibre low <3g per 100g.
/// Never a medical claim, never "unsafe" — only "high/low relative to this
/// reference" or "no data".
enum NutrientLevel { high, moderate, low, unknown }

class NutritionHighlight {
  const NutritionHighlight({required this.label, required this.level});
  final String label; // e.g. "High sodium"
  final NutrientLevel level;
}

List<NutritionHighlight> interpretNutrition(NutritionFacts? facts) {
  if (facts == null) return const [];
  final highlights = <NutritionHighlight>[];

  if (facts.sodiumMg != null) {
    highlights.add(NutritionHighlight(label: 'Sodium', level: facts.sodiumMg! >= 600 ? NutrientLevel.high : (facts.sodiumMg! <= 120 ? NutrientLevel.low : NutrientLevel.moderate)));
  }
  if (facts.sugarG != null) {
    highlights.add(NutritionHighlight(label: 'Sugar', level: facts.sugarG! >= 22.5 ? NutrientLevel.high : (facts.sugarG! <= 5 ? NutrientLevel.low : NutrientLevel.moderate)));
  }
  if (facts.saturatedFatG != null) {
    highlights.add(NutritionHighlight(label: 'Saturated fat', level: facts.saturatedFatG! >= 5 ? NutrientLevel.high : (facts.saturatedFatG! <= 1.5 ? NutrientLevel.low : NutrientLevel.moderate)));
  }
  if (facts.fibreG != null) {
    highlights.add(NutritionHighlight(label: 'Fibre', level: facts.fibreG! < 3 ? NutrientLevel.low : NutrientLevel.high));
  }
  return highlights;
}

/// §25 health-aware analysis — only acts on information the user has
/// voluntarily recorded elsewhere (BP risk factors needing sodium
/// awareness) and never assumes a condition. Returns an empty list when
/// nothing applies; never blocks or discourages a purchase.
List<String> healthAwareNotes(NutritionFacts? facts, {required bool watchingSodium}) {
  if (facts == null) return const [];
  final notes = <String>[];
  if (watchingSodium && facts.sodiumMg != null && facts.sodiumMg! >= 600) {
    notes.add('This product is relatively high in sodium — you indicated you\'re tracking sodium intake.');
  }
  return notes;
}
