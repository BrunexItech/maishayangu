import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'domain/goal_categories.dart';
import 'domain/goal_templates.dart';

/// §21 — Goal Templates: selecting one only pre-fills Create Goal, never
/// creates a goal by itself.
class GoalTemplatesScreen extends StatefulWidget {
  const GoalTemplatesScreen({super.key});

  @override
  State<GoalTemplatesScreen> createState() => _GoalTemplatesScreenState();
}

class _GoalTemplatesScreenState extends State<GoalTemplatesScreen> {
  String? _categoryFilter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filtered = _categoryFilter == null ? goalTemplates : goalTemplates.where((t) => t.categoryId == _categoryFilter).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsTemplatesTitle)),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                Padding(padding: const EdgeInsets.only(right: AppSpacing.xs), child: ChoiceChip(label: Text(l10n.commonAll), selected: _categoryFilter == null, onSelected: (_) => setState(() => _categoryFilter = null))),
                for (final id in goalTemplateCategoryIds)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: ChoiceChip(label: Text(goalCategoryById(id)?.label ?? id), selected: _categoryFilter == id, onSelected: (_) => setState(() => _categoryFilter = id)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final template = filtered[index];
                final category = goalCategoryById(template.categoryId);
                return Card(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: AppColors.softLavender, child: Icon(category?.icon ?? Icons.flag_outlined, color: AppColors.primary)),
                    title: Text(template.title),
                    subtitle: Text(template.description),
                    trailing: TextButton(onPressed: () => context.push('/goals/add', extra: {'template': template}), child: Text(l10n.commonAdd)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
