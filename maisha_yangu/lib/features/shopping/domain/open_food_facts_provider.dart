import 'package:dio/dio.dart';
import 'product_provider.dart';

/// §24 product lookup via the free, keyless Open Food Facts API — chosen
/// over a paid retail database because it needs no account/configuration
/// to actually work today, and has real (if incomplete) coverage of
/// packaged foods sold in Kenya and across Africa. If this call fails or
/// times out, [lookup] returns `LookupResult.notFound()` rather than
/// throwing, so the caller's "product not found" flow (manual entry) is
/// always reachable — the spec's own documented fallback for incomplete
/// coverage (§24).
class OpenFoodFactsProvider implements ProductLookupProvider {
  OpenFoodFactsProvider() : _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8), receiveTimeout: const Duration(seconds: 8)));
  final Dio _dio;

  @override
  Future<LookupResult> lookup(String barcode) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('https://world.openfoodfacts.org/api/v2/product/$barcode.json');
      final data = response.data;
      if (data == null || data['status'] != 1) return const LookupResult.notFound();
      final product = data['product'] as Map<String, dynamic>?;
      if (product == null) return const LookupResult.notFound();

      final nutriments = product['nutriments'] as Map<String, dynamic>? ?? {};
      double? asDouble(String key) => (nutriments[key] as num?)?.toDouble();

      return LookupResult(
        found: true,
        product: ProductLookup(
          barcode: barcode,
          name: product['product_name'] as String?,
          brand: product['brands'] as String?,
          category: (product['categories'] as String?)?.split(',').first.trim(),
          imageUrl: product['image_front_url'] as String? ?? product['image_url'] as String?,
          ingredientsText: product['ingredients_text'] as String?,
          servingSize: product['serving_size'] as String?,
          allergens: (product['allergens_tags'] as List<dynamic>?)?.map((e) => e.toString().replaceFirst('en:', '')).toList() ?? const [],
          nutrition: NutritionFacts(
            basis: 'per_100g',
            caloriesKcal: asDouble('energy-kcal_100g'),
            sugarG: asDouble('sugars_100g'),
            carbohydrateG: asDouble('carbohydrates_100g'),
            proteinG: asDouble('proteins_100g'),
            fatG: asDouble('fat_100g'),
            saturatedFatG: asDouble('saturated-fat_100g'),
            transFatG: asDouble('trans-fat_100g'),
            sodiumMg: asDouble('sodium_100g') != null ? asDouble('sodium_100g')! * 1000 : null,
            fibreG: asDouble('fiber_100g'),
          ),
        ),
      );
    } on DioException {
      return const LookupResult.notFound();
    }
  }
}
