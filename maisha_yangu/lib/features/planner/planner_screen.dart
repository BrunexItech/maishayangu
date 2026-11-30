import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/planner_providers.dart';
import 'data/planner_repository.dart';
import 'domain/planner_enums.dart';

/// §5 — Planner Overview: today's summary, timeline, quick actions and an
/// upcoming preview, all computed from real tasks/events (never fabricated).
class PlannerScreen extends ConsumerWidget {
  const PlannerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final todayAsync = ref.watch(todayTasksProvider);
    final overdueAsync = ref.watch(overdueTasksProvider);
    final eventsAsync = ref.watch(upcomingEventsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.plannerTitle),
        actions: [
          IconButton(icon: const Icon(Icons.calendar_month_outlined), onPressed: () => context.push('/planner/calendar')),
          IconButton(icon: const Icon(Icons.insights_outlined), onPressed: () => context.push('/planner/insights')),
          PopupMenuButton<String>(
            onSelected: (route) => context.push('/planner/$route'),
            itemBuilder: (context) => [
              PopupMenuItem(value: 'tasks', child: Text(l10n.plannerMyTasksTitle)),
              PopupMenuItem(value: 'schedule', child: Text(l10n.plannerScheduleTitle)),
              PopupMenuItem(value: 'weekly-review', child: Text(l10n.plannerWeeklyReviewTitle)),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/planner/tasks/add'),
        icon: const Icon(Icons.add),
        label: Text(l10n.plannerAddTask),
      ),
      body: RefreshIndicator(
        onRefresh: () async => invalidateAllPlannerData(ref),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Text(l10n.plannerOverviewTagline, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.md),
            todayAsync.when(
              data: (today) => overdueAsync.when(
                data: (overdue) => _SummaryCard(today: today, overdue: overdue),
                loading: () => const SizedBox(height: 90, child: Center(child: CircularProgressIndicator())),
                error: (_, __) => const SizedBox.shrink(),
              ),
              loading: () => const SizedBox(height: 90, child: Center(child: CircularProgressIndicator())),
              error: (_, __) => EmptyState(icon: Icons.cloud_off_outlined, message: l10n.plannerCouldNotLoad),
            ),
            const SizedBox(height: AppSpacing.md),
            _QuickActionsRow(),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.plannerTodaysTimeline, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            todayAsync.when(
              data: (today) {
                if (today.isEmpty) {
                  return EmptyState(icon: Icons.event_available_outlined, message: l10n.plannerNothingToday);
                }
                final sorted = [...today]..sort((a, b) {
                    final at = a.dueAt ?? a.startAt ?? DateTime(2100);
                    final bt = b.dueAt ?? b.startAt ?? DateTime(2100);
                    return at.compareTo(bt);
                  });
                return Column(children: [for (final t in sorted) _TimelineTaskTile(task: t)]);
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.plannerUpcoming, style: Theme.of(context).textTheme.titleMedium),
                TextButton(onPressed: () => context.push('/planner/events'), child: Text(l10n.commonViewAll)),
              ],
            ),
            eventsAsync.when(
              data: (events) {
                if (events.isEmpty) return Text(l10n.plannerNoUpcomingEvents, style: Theme.of(context).textTheme.bodySmall);
                return Column(
                  children: [
                    for (final e in events.take(3))
                      Card(
                        child: ListTile(
                          leading: const Icon(Icons.event_outlined, color: AppColors.primary),
                          title: Text(e.title),
                          subtitle: Text('${e.startsAt.day}/${e.startsAt.month} · ${e.startsAt.hour.toString().padLeft(2, '0')}:${e.startsAt.minute.toString().padLeft(2, '0')}'),
                        ),
                      ),
                  ],
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.today, required this.overdue});
  final List<PlannerTask> today;
  final List<PlannerTask> overdue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final completed = today.where((t) => t.status == TaskStatus.completed).length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            _Stat(value: '${today.length}', label: l10n.plannerStatScheduled),
            _Stat(value: '$completed', label: l10n.plannerStatCompleted),
            _Stat(value: '${today.length - completed}', label: l10n.plannerStatRemaining),
            _Stat(value: '${overdue.length}', label: l10n.plannerStatOverdue, highlight: overdue.isNotEmpty),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.highlight = false});
  final String value;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: highlight ? AppColors.statusWarning : AppColors.primary, fontWeight: FontWeight.bold)),
          Text(label, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          OutlinedButton.icon(onPressed: () => context.push('/planner/tasks/add'), icon: const Icon(Icons.add_task), label: Text(l10n.plannerAddTask)),
          const SizedBox(width: AppSpacing.sm),
          OutlinedButton.icon(onPressed: () => context.push('/planner/events/add'), icon: const Icon(Icons.event_outlined), label: Text(l10n.plannerAddEvent)),
          const SizedBox(width: AppSpacing.sm),
          OutlinedButton.icon(onPressed: () => context.push('/planner/plan-day'), icon: const Icon(Icons.wb_sunny_outlined), label: Text(l10n.plannerPlanMyDay)),
          const SizedBox(width: AppSpacing.sm),
          OutlinedButton.icon(onPressed: () => context.push('/planner/calendar'), icon: const Icon(Icons.calendar_month_outlined), label: Text(l10n.plannerOpenCalendar)),
        ],
      ),
    );
  }
}

class _TimelineTaskTile extends ConsumerWidget {
  const _TimelineTaskTile({required this.task});
  final PlannerTask task;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final time = task.dueAt ?? task.startAt;
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: CheckboxListTile(
        value: task.status == TaskStatus.completed,
        activeColor: AppColors.primary,
        title: Text(task.title, style: TextStyle(decoration: task.status == TaskStatus.completed ? TextDecoration.lineThrough : null)),
        subtitle: time != null ? Text('${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}${task.category != null ? ' · ${task.category}' : ''}') : null,
        secondary: task.isOverdue ? const Icon(Icons.warning_amber_outlined, color: AppColors.statusWarning) : null,
        onChanged: (checked) async {
          await ref.read(plannerRepositoryProvider).updateTask(task.id, status: checked == true ? TaskStatus.completed : TaskStatus.pending);
          invalidateAllPlannerData(ref);
        },
      ),
    );
  }
}
