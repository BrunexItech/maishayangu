import '../../../core/network/api_client.dart';

class FoodItem {
  FoodItem({required this.id, required this.name});
  final String id;
  final String name;

  factory FoodItem.fromJson(Map<String, dynamic> json) => FoodItem(
        id: json['id'] as String,
        name: json['name'] as String,
      );
}

class MealItem {
  MealItem({this.foodItemId, this.foodName, this.freeTextDescription, this.portionDescription});
  final String? foodItemId;
  final String? foodName;
  final String? freeTextDescription;
  final String? portionDescription;

  String get displayName => foodName ?? freeTextDescription ?? '';

  factory MealItem.fromJson(Map<String, dynamic> json) => MealItem(
        foodItemId: json['food_item_id'] as String?,
        foodName: json['food_name'] as String?,
        freeTextDescription: json['free_text_description'] as String?,
        portionDescription: json['portion_description'] as String?,
      );
}

class Meal {
  Meal({required this.id, required this.mealType, required this.occurredAt, this.notes, required this.items});
  final String id;
  final String mealType;
  final DateTime occurredAt;
  final String? notes;
  final List<MealItem> items;

  factory Meal.fromJson(Map<String, dynamic> json) => Meal(
        id: json['id'] as String,
        mealType: json['meal_type'] as String,
        occurredAt: DateTime.parse(json['occurred_at'] as String),
        notes: json['notes'] as String?,
        items: (json['items'] as List<dynamic>? ?? [])
            .map((e) => MealItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

/// Draft input for one meal item before it's sent to the server — either a
/// matched [foodItemId] or a [freeTextDescription], never both filled.
class MealItemDraft {
  MealItemDraft({this.foodItemId, this.displayName, this.freeTextDescription, this.portionDescription});
  final String? foodItemId;
  final String? displayName;
  final String? freeTextDescription;
  final String? portionDescription;

  String get label => displayName ?? freeTextDescription ?? '';

  Map<String, dynamic> toJson() => {
        if (foodItemId != null) 'foodItemId': foodItemId,
        if (freeTextDescription != null) 'freeTextDescription': freeTextDescription,
        if (portionDescription != null) 'portionDescription': portionDescription,
      };
}

/// Nutrition & Lifestyle Recommendations — rule-based nudges from the
/// user's own logging patterns (meals, hydration, sleep, activity), never
/// calorie/macro-based (see backend/src/modules/nutrition/recommendations.ts).
class LifestyleRecommendation {
  LifestyleRecommendation({required this.id, required this.title, required this.body, required this.basis});
  final String id;
  final String title;
  final String body;
  final String basis;

  factory LifestyleRecommendation.fromJson(Map<String, dynamic> json) => LifestyleRecommendation(
        id: json['id'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        basis: json['basis'] as String,
      );
}

/// §9.2 nutrition — descriptive portions and food names only, never a
/// calorie number: the backend doesn't compute or store one (see
/// backend/migrations/0007_nutrition.sql), so this client has nothing to
/// show that would look like false precision.
class NutritionRepository {
  NutritionRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<List<FoodItem>> searchFoods(String query) async {
    final response = await _apiClient.dio.get<List<dynamic>>(
      '/nutrition/foods',
      queryParameters: query.trim().isEmpty ? null : {'search': query.trim()},
    );
    return response.data!.map((e) => FoodItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Meal> createMeal({
    required String mealType,
    required DateTime occurredAt,
    String? notes,
    required List<MealItemDraft> items,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/nutrition/meals', data: {
      'mealType': mealType,
      'occurredAt': occurredAt.toIso8601String(),
      if (notes != null) 'notes': notes,
      'items': items.map((e) => e.toJson()).toList(),
    });
    return Meal.fromJson(response.data!);
  }

  Future<List<Meal>> listMeals() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/nutrition/meals');
    return response.data!.map((e) => Meal.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<LifestyleRecommendation>> getLifestyleRecommendations() async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/nutrition/lifestyle-recommendations');
    return (response.data!['recommendations'] as List<dynamic>)
        .map((e) => LifestyleRecommendation.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
