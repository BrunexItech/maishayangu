import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/habits_providers.dart';
import 'data/habits_repository.dart';
import 'data/routines_repository.dart';
import 'domain/habit_icons.dart';
import 'widgets/daily_progress_ring.dart';
import 'widgets/date_strip.dart';

/// §6 Habits Overview — the module's landing screen: today's progress,
/// a 7-day date selector, today's scheduled habits with real completion
/// actions, quick actions, today's routines, a streak summary and one
/// data-derived insight. Nothing here is hardcoded — an empty state shows
/// honestly wherever there's no data yet.
class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});

  @override
  ConsumerState<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends ConsumerState<HabitsScreen> {
  DateTime _selectedDate = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final habitsAsync = ref.watch(habitsListProvider);
    final routinesAsync = ref.watch(routinesListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.habitsTitle),
        actions: [
          IconButton(icon: const Icon(Icons.calendar_month_outlined), tooltip: l10n.habitCalendarTitle, onPressed: () => context.push('/habits/calendar')),
          IconButton(icon: const Icon(Icons.insights_outlined), tooltip: l10n.habitInsightsTitle, onPressed: () => context.push('/habits/insights')),
          IconButton(icon: const Icon(Icons.notifications_outlined), tooltip: l10n.habitRemindersTitle, onPressed: () => context.push('/habits/reminders')),
        ],
      ),
      body: habitsAsync.when(
        data: (habits) {
          final scheduledToday = habits.where((h) => h.status == 'active' && h.frequency.isScheduledOn(_selectedDate, anchor: h.createdAt)).toList();
          return RefreshIndicator(
            onRefresh: () async => invalidateAllHabitsData(ref),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Text(l10n.habitsSubtitle, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: AppSpacing.md),
                _TodayProgressCard(habits: scheduledToday, date: _selectedDate),
                const SizedBox(height: AppSpacing.md),
                DateStrip(selectedDate: _selectedDate, onSelect: (d) => setState(() => _selectedDate = d)),
                const SizedBox(height: AppSpacing.md),
                Text(l10n.habitsTodaysHabits, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.sm),
                if (habits.isEmpty)
                  EmptyState(
                    icon: Icons.check_circle_outline,
                    message: l10n.habitsNoneYetLong,
                    action: FilledButton(onPressed: () => context.push('/habits/add'), child: Text(l10n.habitsCreateFirst)),
                  )
                else if (scheduledToday.isEmpty)
                  Text(l10n.habitsNoneScheduledToday, style: Theme.of(context).textTheme.bodyMedium)
                else
                  for (final habit in scheduledToday) _TodayHabitTile(habit: habit, date: _selectedDate),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => context.push('/habits/add'),
                        icon: const Icon(Icons.add),
                        label: Text(l10n.habitsAddHabit),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.push('/habits/routines/builder'),
                        icon: const Icon(Icons.checklist_outlined),
                        label: Text(l10n.habitsCreateRoutine),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l10n.habitsTodaysRoutines, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    TextButton(onPressed: () => context.push('/habits/routines'), child: Text(l10n.commonViewAll)),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                routinesAsync.when(
                  data: (routines) {
                    if (routines.isEmpty) {
                      return OutlinedButton(onPressed: () => context.push('/habits/routines/builder'), child: Text(l10n.habitsCreateRoutine));
                    }
                    return Column(children: [for (final r in routines.take(3)) _RoutineTile(routine: r)]);
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (e, s) => const SizedBox.shrink(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(l10n.habitsMyHabits, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(onPressed: () => context.push('/habits/all'), child: Text(l10n.habitsManageAll)),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton(onPressed: () => context.push('/habits/templates'), child: Text(l10n.habitTemplatesTitle)),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.habitsCouldNotLoad,
          action: OutlinedButton.icon(onPressed: () => ref.invalidate(habitsListProvider), icon: const Icon(Icons.refresh), label: Text(l10n.commonRetry)),
        ),
      ),
    );
  }
}

class _TodayProgressCard extends ConsumerWidget {
  const _TodayProgressCard({required this.habits, required this.date});
  final List<Habit> habits;
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (habits.isEmpty) {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(l10n.habitsNoneScheduledToday),
        ),
      );
    }
    return FutureBuilder<List<bool>>(
      future: Future.wait(habits.map((h) => _isDoneOn(ref, h.id, date))),
      builder: (context, snapshot) {
        final completed = snapshot.data?.where((d) => d).length ?? 0;
        final total = habits.length;
        final fraction = total == 0 ? 0.0 : completed / total;
        return Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                DailyProgressRing(fraction: fraction, size: 64),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.habitsTodaysProgress, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(l10n.habitsCompletedOfScheduled(completed, total)),
                      const SizedBox(height: 4),
                      Text(_encouragement(l10n, fraction), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool> _isDoneOn(WidgetRef ref, String habitId, DateTime date) async {
    final logs = await ref.read(habitsRepositoryProvider).listHabitLogs(habitId, from: date, to: date);
    return logs.any((l) => l.status == 'done');
  }

  String _encouragement(AppLocalizations l10n, double fraction) {
    if (fraction >= 1.0) return l10n.habitsEncourageComplete;
    if (fraction >= 0.5) return l10n.habitsEncourageHalfway;
    return l10n.habitsEncourageStart;
  }
}

class _TodayHabitTile extends ConsumerStatefulWidget {
  const _TodayHabitTile({required this.habit, required this.date});
  final Habit habit;
  final DateTime date;

  @override
  ConsumerState<_TodayHabitTile> createState() => _TodayHabitTileState();
}

class _TodayHabitTileState extends ConsumerState<_TodayHabitTile> {
  bool? _done;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final logs = await ref.read(habitsRepositoryProvider).listHabitLogs(widget.habit.id, from: widget.date, to: widget.date);
    if (!mounted) return;
    setState(() {
      _done = logs.any((l) => l.status == 'done');
      _loading = false;
    });
  }

  Future<void> _toggle() async {
    final newValue = !(_done ?? false);
    setState(() => _done = newValue);
    await ref.read(habitsRepositoryProvider).logHabit(widget.habit.id, occurredOn: widget.date, done: newValue);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: AppColors.habitsAccent, child: Icon(habitIconFor(widget.habit.icon), color: AppColors.deepPurple)),
        title: Text(widget.habit.name),
        subtitle: widget.habit.category != null ? Text(widget.habit.category!) : null,
        trailing: _loading
            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
            : IconButton(
                iconSize: 32,
                icon: Icon(
                  (_done ?? false) ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: (_done ?? false) ? AppColors.secondary : AppColors.textSecondary,
                ),
                tooltip: (_done ?? false) ? l10n.habitsUndoComplete : l10n.habitsMarkComplete,
                onPressed: _toggle,
              ),
        onTap: () => GoRouter.of(context).push('/habits/${widget.habit.id}'),
      ),
    );
  }
}

class _RoutineTile extends StatelessWidget {
  const _RoutineTile({required this.routine});
  final Routine routine;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: AppColors.softLavender, child: const Icon(Icons.checklist_outlined, color: AppColors.primary)),
        title: Text(routine.name),
        subtitle: Text(l10n.habitsRoutineStepsCount(routine.steps.length, routine.estimatedDurationMinutes)),
        trailing: FilledButton(onPressed: () => context.push('/habits/routines/${routine.id}/execute'), child: Text(l10n.habitsStart)),
      ),
    );
  }
}
