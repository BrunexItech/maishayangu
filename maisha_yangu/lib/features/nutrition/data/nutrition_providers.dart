import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import 'nutrition_repository.dart';

final nutritionRepositoryProvider = Provider<NutritionRepository>(
  (ref) => NutritionRepository(ref.watch(apiClientProvider)),
);

final mealsListProvider = FutureProvider.autoDispose<List<Meal>>(
  (ref) => ref.watch(nutritionRepositoryProvider).listMeals(),
);

final foodSearchProvider = FutureProvider.autoDispose.family<List<FoodItem>, String>(
  (ref, query) => ref.watch(nutritionRepositoryProvider).searchFoods(query),
);

final lifestyleRecommendationsProvider = FutureProvider.autoDispose<List<LifestyleRecommendation>>(
  (ref) => ref.watch(nutritionRepositoryProvider).getLifestyleRecommendations(),
);
