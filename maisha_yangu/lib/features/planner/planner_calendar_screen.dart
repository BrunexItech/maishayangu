import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/planner_providers.dart';
import 'data/planner_repository.dart';

enum _CalendarView { month, week, day }

/// §10 — a real, interactive calendar (never a static grid): month/week/day
/// views, derived from actual tasks, events and time blocks.
class PlannerCalendarScreen extends ConsumerStatefulWidget {
  const PlannerCalendarScreen({super.key});

  @override
  ConsumerState<PlannerCalendarScreen> createState() => _PlannerCalendarScreenState();
}

class _PlannerCalendarScreenState extends ConsumerState<PlannerCalendarScreen> {
  _CalendarView _view = _CalendarView.month;
  DateTime _focused = DateTime.now();
  DateTime _selected = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final monthStart = DateTime(_focused.year, _focused.month, 1);
    final monthEnd = DateTime(_focused.year, _focused.month + 1, 0, 23, 59);
    final tasksAsync = ref.watch(allTasksProvider);
    final eventsAsync = ref.watch(eventsInRangeProvider((from: monthStart, to: monthEnd)));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.plannerCalendarTitle),
        actions: [
          TextButton(onPressed: () => setState(() { _focused = DateTime.now(); _selected = DateTime.now(); }), child: Text(l10n.plannerToday)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
            child: SegmentedButton<_CalendarView>(
              segments: [
                ButtonSegment(value: _CalendarView.month, label: Text(l10n.plannerViewMonth)),
                ButtonSegment(value: _CalendarView.week, label: Text(l10n.plannerViewWeek)),
                ButtonSegment(value: _CalendarView.day, label: Text(l10n.plannerViewDay)),
              ],
              selected: {_view},
              onSelectionChanged: (s) => setState(() => _view = s.first),
            ),
          ),
          Expanded(
            child: tasksAsync.when(
              data: (tasks) => eventsAsync.when(
                data: (events) => switch (_view) {
                  _CalendarView.month => _MonthView(
                      focused: _focused,
                      selected: _selected,
                      tasks: tasks,
                      events: events,
                      onPrev: () => setState(() => _focused = DateTime(_focused.year, _focused.month - 1)),
                      onNext: () => setState(() => _focused = DateTime(_focused.year, _focused.month + 1)),
                      onSelect: (d) => setState(() => _selected = d),
                    ),
                  _CalendarView.week => _WeekView(selected: _selected, tasks: tasks, events: events, onSelect: (d) => setState(() => _selected = d)),
                  _CalendarView.day => _DayView(date: _selected, tasks: tasks, events: events),
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, __) => Center(child: Text(l10n.plannerCouldNotLoad)),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Center(child: Text(l10n.plannerCouldNotLoad)),
            ),
          ),
        ],
      ),
    );
  }
}

bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

class _MonthView extends StatelessWidget {
  const _MonthView({required this.focused, required this.selected, required this.tasks, required this.events, required this.onPrev, required this.onNext, required this.onSelect});
  final DateTime focused;
  final DateTime selected;
  final List<PlannerTask> tasks;
  final List<PlannerEvent> events;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(focused.year, focused.month, 1);
    final daysInMonth = DateTime(focused.year, focused.month + 1, 0).day;
    final leadingBlanks = (firstDay.weekday - 1) % 7;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(icon: const Icon(Icons.chevron_left), onPressed: onPrev),
                    Text('${focused.year}-${focused.month.toString().padLeft(2, '0')}', style: Theme.of(context).textTheme.titleMedium),
                    IconButton(icon: const Icon(Icons.chevron_right), onPressed: onNext),
                  ],
                ),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, childAspectRatio: 1),
                  itemCount: leadingBlanks + daysInMonth,
                  itemBuilder: (context, index) {
                    if (index < leadingBlanks) return const SizedBox.shrink();
                    final day = DateTime(focused.year, focused.month, index - leadingBlanks + 1);
                    final isSelected = _isSameDay(day, selected);
                    final hasTask = tasks.any((t) => t.dueAt != null && _isSameDay(t.dueAt!, day));
                    final hasEvent = events.any((e) => _isSameDay(e.startsAt, day));
                    return InkWell(
                      onTap: () => onSelect(day),
                      child: Container(
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.softLavender : null,
                          border: isSelected ? Border.all(color: AppColors.primary, width: 1.5) : null,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('${day.day}', style: TextStyle(color: isSelected ? AppColors.deepPurple : AppColors.textPrimary(context))),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasTask) Container(margin: const EdgeInsets.all(1), width: 4, height: 4, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                                if (hasEvent) Container(margin: const EdgeInsets.all(1), width: 4, height: 4, decoration: const BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _DayAgenda(date: selected, tasks: tasks, events: events),
      ],
    );
  }
}

class _WeekView extends StatelessWidget {
  const _WeekView({required this.selected, required this.tasks, required this.events, required this.onSelect});
  final DateTime selected;
  final List<PlannerTask> tasks;
  final List<PlannerEvent> events;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final startOfWeek = selected.subtract(Duration(days: selected.weekday - 1));
    final days = List.generate(7, (i) => DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day + i));
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        SizedBox(
          height: 72,
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onSelect(days[i]),
                    child: Container(
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: _isSameDay(days[i], selected) ? AppColors.softLavender : null,
                        border: Border.all(color: AppColors.borderFor(context)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [Text(labels[i], style: Theme.of(context).textTheme.bodySmall), Text('${days[i].day}', style: const TextStyle(fontWeight: FontWeight.bold))],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _DayAgenda(date: selected, tasks: tasks, events: events),
      ],
    );
  }
}

class _DayView extends StatelessWidget {
  const _DayView({required this.date, required this.tasks, required this.events});
  final DateTime date;
  final List<PlannerTask> tasks;
  final List<PlannerEvent> events;

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(AppSpacing.md), children: [_DayAgenda(date: date, tasks: tasks, events: events)]);
  }
}

class _DayAgenda extends StatelessWidget {
  const _DayAgenda({required this.date, required this.tasks, required this.events});
  final DateTime date;
  final List<PlannerTask> tasks;
  final List<PlannerEvent> events;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dayTasks = tasks.where((t) => t.dueAt != null && _isSameDay(t.dueAt!, date)).toList();
    final dayEvents = events.where((e) => _isSameDay(e.startsAt, date)).toList();

    if (dayTasks.isEmpty && dayEvents.isEmpty) {
      return Text(l10n.plannerNothingScheduledThisDay, style: Theme.of(context).textTheme.bodySmall);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final e in dayEvents)
          Card(child: ListTile(leading: const Icon(Icons.event_outlined, color: AppColors.secondary), title: Text(e.title), subtitle: Text('${e.startsAt.hour.toString().padLeft(2, '0')}:${e.startsAt.minute.toString().padLeft(2, '0')}'))),
        for (final t in dayTasks)
          Card(
            child: ListTile(
              onTap: () => context.push('/planner/tasks/${t.id}/edit', extra: t),
              leading: Icon(Icons.task_alt_outlined, color: t.status.name == 'completed' ? AppColors.secondary : AppColors.primary),
              title: Text(t.title),
              subtitle: t.dueAt != null ? Text('${t.dueAt!.hour.toString().padLeft(2, '0')}:${t.dueAt!.minute.toString().padLeft(2, '0')}') : null,
            ),
          ),
      ],
    );
  }
}
