import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/planner_providers.dart';
import 'data/planner_repository.dart';
import 'domain/planner_enums.dart';

enum _TaskView { all, today, upcoming, overdue, completed, unscheduled }
enum _SortMode { dueDate, priority, recent, alphabetical }

/// §6 — My Tasks: views/filters, categories, sorting, search, and
/// management actions (edit/complete/reopen/reschedule/archive/delete).
class MyTasksScreen extends ConsumerStatefulWidget {
  const MyTasksScreen({super.key});

  @override
  ConsumerState<MyTasksScreen> createState() => _MyTasksScreenState();
}

class _MyTasksScreenState extends ConsumerState<MyTasksScreen> {
  _TaskView _view = _TaskView.all;
  _SortMode _sort = _SortMode.dueDate;
  String? _categoryFilter;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tasksAsync = ref.watch(allTasksProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.plannerMyTasksTitle),
        actions: [IconButton(icon: const Icon(Icons.add), onPressed: () => context.push('/planner/tasks/add'))],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
            child: TextField(
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l10n.plannerSearchTasks, isDense: true, border: const OutlineInputBorder()),
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                _Chip(label: l10n.commonAll, selected: _view == _TaskView.all, onTap: () => setState(() => _view = _TaskView.all)),
                _Chip(label: l10n.plannerViewToday, selected: _view == _TaskView.today, onTap: () => setState(() => _view = _TaskView.today)),
                _Chip(label: l10n.plannerViewUpcoming, selected: _view == _TaskView.upcoming, onTap: () => setState(() => _view = _TaskView.upcoming)),
                _Chip(label: l10n.plannerViewOverdue, selected: _view == _TaskView.overdue, onTap: () => setState(() => _view = _TaskView.overdue)),
                _Chip(label: l10n.plannerViewCompleted, selected: _view == _TaskView.completed, onTap: () => setState(() => _view = _TaskView.completed)),
                _Chip(label: l10n.plannerViewUnscheduled, selected: _view == _TaskView.unscheduled, onTap: () => setState(() => _view = _TaskView.unscheduled)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                PopupMenuButton<_SortMode>(
                  initialValue: _sort,
                  onSelected: (mode) => setState(() => _sort = mode),
                  itemBuilder: (context) => [
                    PopupMenuItem(value: _SortMode.dueDate, child: Text(l10n.plannerSortDueDate)),
                    PopupMenuItem(value: _SortMode.priority, child: Text(l10n.goalsSortPriority)),
                    PopupMenuItem(value: _SortMode.recent, child: Text(l10n.goalsSortRecent)),
                    PopupMenuItem(value: _SortMode.alphabetical, child: Text(l10n.goalsSortAlphabetical)),
                  ],
                  child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.sort, size: 18), const SizedBox(width: 4), Text(l10n.commonSort)]),
                ),
              ],
            ),
          ),
          Expanded(
            child: tasksAsync.when(
              data: (tasks) {
                var filtered = _applyView(tasks);
                if (_categoryFilter != null) filtered = filtered.where((t) => t.category == _categoryFilter).toList();
                if (_search.isNotEmpty) filtered = filtered.where((t) => t.title.toLowerCase().contains(_search)).toList();
                filtered = _sorted(filtered);
                if (filtered.isEmpty) {
                  return EmptyState(icon: Icons.task_alt_outlined, message: l10n.plannerNoneYet, action: FilledButton(onPressed: () => context.push('/planner/tasks/add'), child: Text(l10n.plannerAddTask)));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) => _TaskCard(task: filtered[index]),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => EmptyState(
                icon: Icons.cloud_off_outlined,
                message: l10n.plannerCouldNotLoad,
                action: OutlinedButton.icon(onPressed: () => ref.invalidate(allTasksProvider), icon: const Icon(Icons.refresh), label: Text(l10n.commonRetry)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<PlannerTask> _applyView(List<PlannerTask> tasks) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = todayStart.add(const Duration(days: 1));
    return switch (_view) {
      _TaskView.all => tasks.where((t) => !t.archived).toList(),
      _TaskView.today => tasks.where((t) => t.dueAt != null && t.dueAt!.isAfter(todayStart) && t.dueAt!.isBefore(todayEnd)).toList(),
      _TaskView.upcoming => tasks.where((t) => t.dueAt != null && t.dueAt!.isAfter(todayEnd) && t.status != TaskStatus.completed).toList(),
      _TaskView.overdue => tasks.where((t) => t.isOverdue).toList(),
      _TaskView.completed => tasks.where((t) => t.status == TaskStatus.completed).toList(),
      _TaskView.unscheduled => tasks.where((t) => t.dueAt == null && !t.archived).toList(),
    };
  }

  List<PlannerTask> _sorted(List<PlannerTask> tasks) {
    final list = [...tasks];
    switch (_sort) {
      case _SortMode.dueDate:
        list.sort((a, b) {
          if (a.dueAt == null && b.dueAt == null) return 0;
          if (a.dueAt == null) return 1;
          if (b.dueAt == null) return -1;
          return a.dueAt!.compareTo(b.dueAt!);
        });
      case _SortMode.priority:
        const order = {TaskPriority.urgent: 0, TaskPriority.high: 1, TaskPriority.normal: 2, TaskPriority.low: 3};
        list.sort((a, b) => order[a.priority]!.compareTo(order[b.priority]!));
      case _SortMode.recent:
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      case _SortMode.alphabetical:
        list.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    }
    return list;
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});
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

class _TaskCard extends ConsumerWidget {
  const _TaskCard({required this.task});
  final PlannerTask task;

  Color _priorityColor() => switch (task.priority) {
        TaskPriority.urgent => AppColors.statusNegative,
        TaskPriority.high => AppColors.statusWarning,
        TaskPriority.normal => AppColors.primary,
        TaskPriority.low => AppColors.textSecondary,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: ListTile(
        onTap: () => context.push('/planner/tasks/${task.id}/edit', extra: task),
        leading: Checkbox(
          value: task.status == TaskStatus.completed,
          activeColor: AppColors.primary,
          onChanged: (checked) async {
            await ref.read(plannerRepositoryProvider).updateTask(task.id, status: checked == true ? TaskStatus.completed : TaskStatus.pending);
            invalidateAllPlannerData(ref);
          },
        ),
        title: Text(task.title, style: TextStyle(decoration: task.status == TaskStatus.completed ? TextDecoration.lineThrough : null)),
        subtitle: Row(
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: _priorityColor(), shape: BoxShape.circle)),
            const SizedBox(width: 6),
            if (task.dueAt != null) Text('${task.dueAt!.day}/${task.dueAt!.month}', style: Theme.of(context).textTheme.bodySmall),
            if (task.category != null) Text(' · ${task.category}', style: Theme.of(context).textTheme.bodySmall),
            if (task.isOverdue) Text(' · ${l10n.plannerOverdueLabel}', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.statusNegative)),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (action) async {
            final repo = ref.read(plannerRepositoryProvider);
            switch (action) {
              case 'edit':
                context.push('/planner/tasks/${task.id}/edit', extra: task);
              case 'priority_today':
                await repo.updateTask(task.id, priorityDate: DateTime.now());
              case 'defer':
                await repo.updateTask(task.id, status: TaskStatus.deferred);
              case 'archive':
                await repo.updateTask(task.id, archived: true);
              case 'delete':
                await repo.deleteTask(task.id);
            }
            invalidateAllPlannerData(ref);
          },
          itemBuilder: (context) => [
            PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
            PopupMenuItem(value: 'priority_today', child: Text(l10n.plannerMakeTodayPriority)),
            PopupMenuItem(value: 'defer', child: Text(l10n.plannerDefer)),
            PopupMenuItem(value: 'archive', child: Text(l10n.goalsArchive)),
            PopupMenuItem(value: 'delete', child: Text(l10n.commonDelete)),
          ],
        ),
      ),
    );
  }
}
