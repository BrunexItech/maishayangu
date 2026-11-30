import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/goals_providers.dart';
import 'data/goals_repository.dart';
import 'domain/goal_categories.dart';
import 'domain/goal_enums.dart';

enum _SortMode { recent, targetDate, priority, alphabetical }

/// §8 — My Goals: category filters, status filters, sorting, and the
/// management actions (edit/pause/resume/archive/delete/mark complete).
class MyGoalsScreen extends ConsumerStatefulWidget {
  const MyGoalsScreen({super.key});

  @override
  ConsumerState<MyGoalsScreen> createState() => _MyGoalsScreenState();
}

class _MyGoalsScreenState extends ConsumerState<MyGoalsScreen> {
  String? _categoryFilter;
  GoalStatus _statusFilter = GoalStatus.active;
  _SortMode _sortMode = _SortMode.recent;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = switch (_statusFilter) {
      GoalStatus.active => activeGoalsListProvider,
      GoalStatus.paused => pausedGoalsListProvider,
      GoalStatus.completed => completedGoalsListProvider,
      GoalStatus.archived => archivedGoalsListProvider,
    };
    final goalsAsync = ref.watch(provider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.goalsMyGoalsTitle),
        actions: [IconButton(icon: const Icon(Icons.add), onPressed: () => context.push('/goals/add'))],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                _StatusChip(label: l10n.goalsStatusActive, selected: _statusFilter == GoalStatus.active, onTap: () => setState(() => _statusFilter = GoalStatus.active)),
                _StatusChip(label: l10n.goalsStatusPaused, selected: _statusFilter == GoalStatus.paused, onTap: () => setState(() => _statusFilter = GoalStatus.paused)),
                _StatusChip(label: l10n.goalsStatusCompleted, selected: _statusFilter == GoalStatus.completed, onTap: () => setState(() => _statusFilter = GoalStatus.completed)),
                _StatusChip(label: l10n.goalsStatusArchived, selected: _statusFilter == GoalStatus.archived, onTap: () => setState(() => _statusFilter = GoalStatus.archived)),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                _CategoryChip(label: l10n.commonAll, selected: _categoryFilter == null, onTap: () => setState(() => _categoryFilter = null)),
                for (final c in goalCategories)
                  _CategoryChip(label: c.label, selected: _categoryFilter == c.id, onTap: () => setState(() => _categoryFilter = c.id)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                PopupMenuButton<_SortMode>(
                  initialValue: _sortMode,
                  onSelected: (mode) => setState(() => _sortMode = mode),
                  itemBuilder: (context) => [
                    PopupMenuItem(value: _SortMode.recent, child: Text(l10n.goalsSortRecent)),
                    PopupMenuItem(value: _SortMode.targetDate, child: Text(l10n.goalsSortTargetDate)),
                    PopupMenuItem(value: _SortMode.priority, child: Text(l10n.goalsSortPriority)),
                    PopupMenuItem(value: _SortMode.alphabetical, child: Text(l10n.goalsSortAlphabetical)),
                  ],
                  child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.sort, size: 18), const SizedBox(width: 4), Text(l10n.commonSort)]),
                ),
              ],
            ),
          ),
          Expanded(
            child: goalsAsync.when(
              data: (goals) {
                var filtered = _categoryFilter == null ? goals : goals.where((g) => g.category == _categoryFilter).toList();
                filtered = _sorted(filtered);
                if (filtered.isEmpty) {
                  return EmptyState(icon: Icons.flag_outlined, message: l10n.goalsNoneYet);
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) => _GoalManagementCard(goal: filtered[index]),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => EmptyState(
                icon: Icons.cloud_off_outlined,
                message: l10n.goalsCouldNotLoad,
                action: OutlinedButton.icon(onPressed: () => ref.invalidate(provider), icon: const Icon(Icons.refresh), label: Text(l10n.commonRetry)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Goal> _sorted(List<Goal> goals) {
    final list = [...goals];
    switch (_sortMode) {
      case _SortMode.recent:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case _SortMode.targetDate:
        list.sort((a, b) {
          if (a.targetDate == null && b.targetDate == null) return 0;
          if (a.targetDate == null) return 1;
          if (b.targetDate == null) return -1;
          return a.targetDate!.compareTo(b.targetDate!);
        });
      case _SortMode.priority:
        const order = {GoalPriority.high: 0, GoalPriority.medium: 1, GoalPriority.low: 2};
        list.sort((a, b) => order[a.priority]!.compareTo(order[b.priority]!));
      case _SortMode.alphabetical:
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    }
    return list;
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.softLavender,
        labelStyle: TextStyle(color: selected ? AppColors.deepPurple : null),
        side: BorderSide(color: selected ? AppColors.primary : AppColors.borderFor(context)),
      ),
    );
  }
}

class _GoalManagementCard extends ConsumerWidget {
  const _GoalManagementCard({required this.goal});
  final Goal goal;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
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
      await ref.read(goalsRepositoryProvider).deleteGoal(goal.id);
      invalidateAllGoalsData(ref);
    }
  }

  Future<void> _setStatus(WidgetRef ref, GoalStatus status) async {
    await ref.read(goalsRepositoryProvider).updateGoal(goal.id, status: status);
    invalidateAllGoalsData(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final category = goalCategoryById(goal.category);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        onTap: () => context.push('/goals/${goal.id}'),
        leading: CircleAvatar(backgroundColor: AppColors.goalsAccent, child: Icon(category?.icon ?? Icons.flag_outlined, color: AppColors.deepPurple)),
        title: Text(goal.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(category?.label ?? goal.category ?? l10n.goalsCategoryOther),
        trailing: PopupMenuButton<String>(
          onSelected: (action) {
            switch (action) {
              case 'edit':
                context.push('/goals/${goal.id}/edit', extra: goal);
              case 'pause':
                _setStatus(ref, GoalStatus.paused);
              case 'resume':
                _setStatus(ref, GoalStatus.active);
              case 'complete':
                _setStatus(ref, GoalStatus.completed);
              case 'archive':
                _setStatus(ref, GoalStatus.archived);
              case 'delete':
                _confirmDelete(context, ref);
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
            if (goal.status == GoalStatus.active) PopupMenuItem(value: 'pause', child: Text(l10n.goalsPause)),
            if (goal.status == GoalStatus.paused) PopupMenuItem(value: 'resume', child: Text(l10n.goalsResume)),
            if (goal.status != GoalStatus.completed) PopupMenuItem(value: 'complete', child: Text(l10n.goalsMarkComplete)),
            if (goal.status != GoalStatus.archived) PopupMenuItem(value: 'archive', child: Text(l10n.goalsArchive)),
            PopupMenuItem(value: 'delete', child: Text(l10n.commonDelete)),
          ],
        ),
      ),
    );
  }
}
