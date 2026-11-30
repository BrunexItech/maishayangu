import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/planner_providers.dart';
import 'data/planner_repository.dart';
import 'domain/planner_enums.dart';

/// §13 — Plan My Day: review today's tasks and unscheduled tasks, mark daily
/// priorities (a date on the task, never a duplicate record), and jot
/// planning notes for the day.
class DailyPlanningScreen extends ConsumerStatefulWidget {
  const DailyPlanningScreen({super.key});

  @override
  ConsumerState<DailyPlanningScreen> createState() => _DailyPlanningScreenState();
}

class _DailyPlanningScreenState extends ConsumerState<DailyPlanningScreen> {
  DateTime _date = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
  final _notesController = TextEditingController();
  bool _notesLoaded = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tasksAsync = ref.watch(allTasksProvider);
    final planAsync = ref.watch(dailyPlanProvider(_date));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.plannerPlanMyDay)),
      body: tasksAsync.when(
        data: (tasks) {
          final dayTasks = tasks.where((t) => t.dueAt != null && _isSameDay(t.dueAt!, _date)).toList();
          final priorities = tasks.where((t) => t.priorityDate != null && _isSameDay(t.priorityDate!, _date)).toList();
          final unscheduled = tasks.where((t) => t.dueAt == null && !t.archived && t.status != TaskStatus.completed).toList();

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime.now().subtract(const Duration(days: 30)), lastDate: DateTime.now().add(const Duration(days: 365)));
                  if (picked != null) setState(() { _date = picked; _notesLoaded = false; });
                },
                icon: const Icon(Icons.event_outlined),
                label: Text('${_date.day}/${_date.month}/${_date.year}'),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.plannerTodaysPriorities, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              if (priorities.isEmpty) Text(l10n.plannerNoPrioritiesYet, style: Theme.of(context).textTheme.bodySmall),
              for (final t in priorities)
                Card(
                  color: AppColors.lavenderTint,
                  child: ListTile(
                    leading: const Icon(Icons.star, color: AppColors.primary),
                    title: Text(t.title),
                    trailing: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () async {
                        await ref.read(plannerRepositoryProvider).updateTask(t.id, clearPriorityDate: true);
                        invalidateAllPlannerData(ref);
                      },
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.plannerScheduledForThisDay, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              if (dayTasks.isEmpty) Text(l10n.plannerNothingScheduledThisDay, style: Theme.of(context).textTheme.bodySmall),
              for (final t in dayTasks) _TaskPlanTile(task: t, isPriority: t.priorityDate != null && _isSameDay(t.priorityDate!, _date), date: _date),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.plannerUnscheduledTasks, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              if (unscheduled.isEmpty) Text(l10n.plannerNoUnscheduledTasks, style: Theme.of(context).textTheme.bodySmall),
              for (final t in unscheduled.take(10))
                Card(
                  child: ListTile(
                    title: Text(t.title),
                    trailing: TextButton(
                      onPressed: () async {
                        await ref.read(plannerRepositoryProvider).updateTask(t.id, dueAt: _date);
                        invalidateAllPlannerData(ref);
                      },
                      child: Text(l10n.plannerScheduleForThisDay),
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),
              Text(l10n.plannerPlanningNotes, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              planAsync.when(
                data: (plan) {
                  if (!_notesLoaded) {
                    _notesController.text = plan.notes ?? '';
                    _notesLoaded = true;
                  }
                  return Column(
                    children: [
                      TextField(controller: _notesController, maxLines: 4, decoration: InputDecoration(hintText: l10n.plannerPlanningNotesHint, border: const OutlineInputBorder())),
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          onPressed: () async {
                            await ref.read(plannerRepositoryProvider).saveDailyPlanNotes(_date, _notesController.text.trim());
                            ref.invalidate(dailyPlanProvider(_date));
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.commonSaved)));
                            }
                          },
                          child: Text(l10n.commonSave),
                        ),
                      ),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.plannerCouldNotLoad)),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

class _TaskPlanTile extends ConsumerWidget {
  const _TaskPlanTile({required this.task, required this.isPriority, required this.date});
  final PlannerTask task;
  final bool isPriority;
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: ListTile(
        onTap: () => context.push('/planner/tasks/${task.id}/edit', extra: task),
        title: Text(task.title),
        subtitle: task.dueAt != null ? Text('${task.dueAt!.hour.toString().padLeft(2, '0')}:${task.dueAt!.minute.toString().padLeft(2, '0')}') : null,
        trailing: IconButton(
          icon: Icon(isPriority ? Icons.star : Icons.star_border, color: AppColors.primary),
          tooltip: l10n.plannerMakeTodayPriority,
          onPressed: () async {
            await ref.read(plannerRepositoryProvider).updateTask(task.id, priorityDate: isPriority ? null : date, clearPriorityDate: isPriority);
            invalidateAllPlannerData(ref);
          },
        ),
      ),
    );
  }
}
