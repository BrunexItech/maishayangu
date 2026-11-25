import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/nutrition_providers.dart';
import 'data/nutrition_repository.dart';

/// §9.2 nutrition — meal log list.
class NutritionScreen extends ConsumerWidget {
  const NutritionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mealsAsync = ref.watch(mealsListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.nutritionTitle)),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await context.push('/nutrition/add');
          ref.invalidate(mealsListProvider);
        },
        child: const Icon(Icons.add),
      ),
      body: mealsAsync.when(
        data: (meals) {
          if (meals.isEmpty) {
            return EmptyState(icon: Icons.restaurant_outlined, message: l10n.nutritionNoneYet);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: meals.length,
            itemBuilder: (context, index) => _MealCard(meal: meals[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.nutritionCouldNotLoad)),
      ),
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({required this.meal});
  final Meal meal;

  String _mealTypeLabel(AppLocalizations l10n) {
    switch (meal.mealType) {
      case 'breakfast':
        return l10n.nutritionMealBreakfast;
      case 'lunch':
        return l10n.nutritionMealLunch;
      case 'supper':
        return l10n.nutritionMealSupper;
      case 'snack':
        return l10n.nutritionMealSnack;
      default:
        return l10n.nutritionMealCustom;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(_mealTypeLabel(l10n), style: Theme.of(context).textTheme.titleMedium),
                Text(
                  '${meal.occurredAt.day}/${meal.occurredAt.month}/${meal.occurredAt.year}',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final item in meal.items)
              Text('• ${item.displayName}${item.portionDescription != null ? " — ${item.portionDescription}" : ""}'),
            if (meal.notes != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(meal.notes!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
