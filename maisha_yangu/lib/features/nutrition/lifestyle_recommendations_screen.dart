import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/nutrition_providers.dart';

/// Nutrition & Lifestyle Recommendations — honest, rule-based nudges from
/// the user's own meal/hydration/sleep/activity logs (never calorie/macro
/// numbers; see backend/src/modules/nutrition/recommendations.ts for why).
class LifestyleRecommendationsScreen extends ConsumerWidget {
  const LifestyleRecommendationsScreen({super.key});

  IconData _iconFor(String id) {
    switch (id) {
      case 'breakfast_skipping':
      case 'irregular_meal_logging':
        return Icons.restaurant_outlined;
      case 'low_hydration':
        return Icons.water_drop_outlined;
      case 'short_sleep':
        return Icons.bedtime_outlined;
      case 'low_activity':
        return Icons.directions_walk_outlined;
      default:
        return Icons.lightbulb_outline;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final recommendationsAsync = ref.watch(lifestyleRecommendationsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.nutritionLifestyleRecommendationsTitle)),
      body: SafeArea(
        child: recommendationsAsync.when(
          data: (recommendations) => ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(l10n.nutritionLifestyleRecommendationsIntro, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: AppSpacing.md),
              if (recommendations.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                  child: Center(child: Text(l10n.nutritionLifestyleRecommendationsEmpty, textAlign: TextAlign.center)),
                )
              else
                for (final recommendation in recommendations)
                  Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: ListTile(
                      leading: Icon(_iconFor(recommendation.id), color: AppColors.secondary),
                      title: Text(recommendation.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Text(recommendation.body),
                          const SizedBox(height: 4),
                          Text(recommendation.basis, style: Theme.of(context).textTheme.labelSmall),
                        ],
                      ),
                      isThreeLine: true,
                    ),
                  ),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => Center(child: Text(l10n.nutritionLifestyleRecommendationsEmpty)),
        ),
      ),
    );
  }
}
