import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/goals_providers.dart';
import 'domain/goal_categories.dart';

/// §18 — Completed Goals: a quiet, tasteful review list (no excessive
/// celebration graphics per spec).
class CompletedGoalsScreen extends ConsumerWidget {
  const CompletedGoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final goalsAsync = ref.watch(completedGoalsListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsCompletedTitle)),
      body: goalsAsync.when(
        data: (goals) {
          if (goals.isEmpty) {
            return EmptyState(icon: Icons.emoji_events_outlined, message: l10n.goalsCompletedEmpty);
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
                  leading: const CircleAvatar(backgroundColor: AppColors.softTeal, child: Icon(Icons.check, color: AppColors.secondary)),
                  title: Text(goal.title),
                  subtitle: Text('${category?.label ?? ''} · ${goal.completedAt != null ? "${goal.completedAt!.day}/${goal.completedAt!.month}/${goal.completedAt!.year}" : ''}'),
                  onTap: () => context.push('/goals/${goal.id}'),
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
