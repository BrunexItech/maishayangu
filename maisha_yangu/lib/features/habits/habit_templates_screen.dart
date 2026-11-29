import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'domain/habit_icons.dart';
import 'domain/habit_templates.dart';

/// §14 Habit Templates — selecting one opens the create form pre-filled;
/// it never creates the habit directly.
class HabitTemplatesScreen extends StatefulWidget {
  const HabitTemplatesScreen({super.key});

  @override
  State<HabitTemplatesScreen> createState() => _HabitTemplatesScreenState();
}

class _HabitTemplatesScreenState extends State<HabitTemplatesScreen> {
  String? _category;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final filtered = habitTemplates.where((t) => _category == null || t.category == _category).toList();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.habitTemplatesTitle)),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                Padding(padding: const EdgeInsets.only(right: AppSpacing.xs), child: ChoiceChip(label: Text(l10n.commonAll), selected: _category == null, onSelected: (_) => setState(() => _category = null))),
                for (final c in habitTemplateCategories)
                  Padding(padding: const EdgeInsets.only(right: AppSpacing.xs), child: ChoiceChip(label: Text(c), selected: _category == c, onSelected: (v) => setState(() => _category = v ? c : null))),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final t = filtered[index];
                return Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
                  child: ListTile(
                    leading: CircleAvatar(backgroundColor: AppColors.softLavender, child: Icon(habitIconFor(t.icon), color: AppColors.primary)),
                    title: Text(t.name),
                    subtitle: Text(t.description),
                    trailing: IconButton(
                      icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                      onPressed: () => context.push('/habits/add', extra: t),
                    ),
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
