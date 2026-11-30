import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/goals_providers.dart';
import 'domain/goal_categories.dart';
import 'domain/goal_enums.dart';

/// §19 — Archived Goals: restore or permanently delete (with confirmation).
class ArchivedGoalsScreen extends ConsumerWidget {
  const ArchivedGoalsScreen({super.key});

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, String goalId) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.goalsDeleteConfirmTitle),
        content: Text(l10n.goalsDeleteConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonDelete)),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(goalsRepositoryProvider).deleteGoal(goalId);
      ref.invalidate(archivedGoalsListProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final goalsAsync = ref.watch(archivedGoalsListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsArchivedTitle)),
      body: goalsAsync.when(
        data: (goals) {
          if (goals.isEmpty) {
            return EmptyState(icon: Icons.archive_outlined, message: l10n.goalsArchivedEmpty);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: goals.length,
            itemBuilder: (context, index) {
              final goal = goals[index];
              final category = goalCategoryById(goal.category);
              return Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: AppColors.borderFor(context), child: Icon(category?.icon ?? Icons.flag_outlined)),
                  title: Text(goal.title),
                  subtitle: Text(category?.label ?? ''),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) async {
                      if (action == 'restore') {
                        await ref.read(goalsRepositoryProvider).updateGoal(goal.id, status: GoalStatus.active);
                        invalidateAllGoalsData(ref);
                      } else if (action == 'delete') {
                        await _confirmDelete(context, ref, goal.id);
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(value: 'restore', child: Text(l10n.goalsRestore)),
                      PopupMenuItem(value: 'delete', child: Text(l10n.commonDelete)),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.goalsCouldNotLoad)),
      ),
    );
  }
}
