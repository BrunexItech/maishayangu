/// §24 "use a flexible product-provider architecture to support additional
/// databases later." [ProductLookupProvider] is the seam: today only
/// [OpenFoodFactsProvider] implements it (free, no API key, reasonable
/// Kenyan/African coverage for packaged foods); a second provider (e.g. a
/// paid retail database) can be added later and tried in sequence without
/// touching any screen.
library;

class LookupResult {
  const LookupResult({required this.found, this.product});
  final bool found;
  final ProductLookup? product;

  const LookupResult.notFound() : found = false, product = null;
}

class ProductLookup {
  const ProductLookup({
    required this.barcode,
    this.name,
    this.brand,
    this.category,
    this.imageUrl,
    this.ingredientsText,
    this.nutrition,
    this.servingSize,
    this.allergens = const [],
  });

  final String barcode;
  final String? name;
  final String? brand;
  final String? category;
  final String? imageUrl;
  final String? ingredientsText;
  final NutritionFacts? nutrition;
  final String? servingSize;
  final List<String> allergens;
}

/// §25: units and serving basis must always be explicit — [perServing] vs
/// [per100g]/[per100ml] are kept as separate, clearly-labelled fields
/// rather than one ambiguous "amount".
class NutritionFacts {
  const NutritionFacts({
    this.basis = 'per_100g',
    this.caloriesKcal,
    this.sugarG,
    this.carbohydrateG,
    this.proteinG,
    this.fatG,
    this.saturatedFatG,
    this.transFatG,
    this.sodiumMg,
    this.fibreG,
  });

  final String basis; // per_100g | per_100ml | per_serving
  final double? caloriesKcal;
  final double? sugarG;
  final double? carbohydrateG;
  final double? proteinG;
  final double? fatG;
  final double? saturatedFatG;
  final double? transFatG;
  final double? sodiumMg;
  final double? fibreG;
}

abstract class ProductLookupProvider {
  Future<LookupResult> lookup(String barcode);
}
