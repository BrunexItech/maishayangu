import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'domain/goal_categories.dart';

/// §9 — explore categories; selecting one opens Create Goal with the
/// category preselected (never auto-creates a goal).
class GoalCategoriesScreen extends StatelessWidget {
  const GoalCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsCategoriesTitle)),
      body: GridView.builder(
        padding: const EdgeInsets.all(AppSpacing.md),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: AppSpacing.sm, crossAxisSpacing: AppSpacing.sm, childAspectRatio: 1.05),
        itemCount: goalCategories.length,
        itemBuilder: (context, index) {
          final category = goalCategories[index];
          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.card),
              onTap: () => context.push('/goals/add', extra: {'categoryId': category.id}),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: AppColors.softLavender, borderRadius: BorderRadius.circular(14)),
                      child: Icon(category.icon, color: AppColors.primary, size: 22),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(category.label, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    if (category.examples.isNotEmpty)
                      Expanded(
                        child: Text(
                          category.examples.first,
                          style: Theme.of(context).textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
