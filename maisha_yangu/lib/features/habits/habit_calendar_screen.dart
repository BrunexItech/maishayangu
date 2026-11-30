import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/habits_providers.dart';
import 'data/habits_repository.dart';

/// §12 Habit Calendar — a real month calendar. A day is marked completed
/// (all scheduled habits done), partial (some done), incomplete (none
/// done but something was scheduled), or left bare if nothing was
/// scheduled that day — §16 "do not treat unscheduled days as missed".
class HabitCalendarScreen extends ConsumerStatefulWidget {
  const HabitCalendarScreen({super.key});

  @override
  ConsumerState<HabitCalendarScreen> createState() => _HabitCalendarScreenState();
}

class _HabitCalendarScreenState extends ConsumerState<HabitCalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final habitsAsync = ref.watch(habitsListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.habitCalendarTitle)),
      body: habitsAsync.when(
        data: (habits) => FutureBuilder<Map<String, List<HabitLog>>>(
          future: _loadLogsForMonth(habits),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final logsByHabit = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1))),
                    Text('${_monthName(_month.month)} ${_month.year}', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1))),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _CalendarGrid(
                  month: _month,
                  selected: _selected,
                  habits: habits,
                  logsByHabit: logsByHabit,
                  onSelect: (d) => setState(() => _selected = d),
                ),
                const SizedBox(height: AppSpacing.md),
                _LegendRow(),
                const SizedBox(height: AppSpacing.lg),
                Text(_dateLabel(_selected), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.sm),
                ..._dayDetails(context, habits, logsByHabit),
              ],
            );
          },
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text(l10n.commonCouldNotLoad)),
      ),
    );
  }

  Future<Map<String, List<HabitLog>>> _loadLogsForMonth(List<Habit> habits) async {
    final repo = ref.read(habitsRepositoryProvider);
    final from = DateTime(_month.year, _month.month, 1);
    final to = DateTime(_month.year, _month.month + 1, 0);
    final result = <String, List<HabitLog>>{};
    for (final h in habits) {
      result[h.id] = await repo.listHabitLogs(h.id, from: from, to: to);
    }
    return result;
  }

  List<Widget> _dayDetails(BuildContext context, List<Habit> habits, Map<String, List<HabitLog>> logsByHabit) {
    final l10n = AppLocalizations.of(context);
    final scheduled = habits.where((h) => h.status == 'active' && h.frequency.isScheduledOn(_selected, anchor: h.createdAt)).toList();
    if (scheduled.isEmpty) return [Text(l10n.habitCalendarNothingScheduled)];
    return [
      for (final h in scheduled)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            _isDone(h, logsByHabit) ? Icons.check_circle : Icons.radio_button_unchecked,
            color: _isDone(h, logsByHabit) ? AppColors.secondary : AppColors.textSecondary,
          ),
          title: Text(h.name),
        ),
    ];
  }

  bool _isDone(Habit h, Map<String, List<HabitLog>> logsByHabit) {
    final logs = logsByHabit[h.id] ?? [];
    return logs.any((l) => _sameDay(l.occurredOn, _selected) && l.status == 'done');
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  String _monthName(int m) => const ['', 'January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'][m];

  String _dateLabel(DateTime d) => '${d.day}/${d.month}/${d.year}';
}

class _CalendarGrid extends StatelessWidget {
  const _CalendarGrid({required this.month, required this.selected, required this.habits, required this.logsByHabit, required this.onSelect});
  final DateTime month;
  final DateTime selected;
  final List<Habit> habits;
  final Map<String, List<HabitLog>> logsByHabit;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = (firstDay.weekday - 1) % 7; // weekday: 1=Mon

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, childAspectRatio: 0.9),
      itemCount: leadingBlanks + daysInMonth,
      itemBuilder: (context, index) {
        if (index < leadingBlanks) return const SizedBox.shrink();
        final day = DateTime(month.year, month.month, index - leadingBlanks + 1);
        final scheduled = habits.where((h) => h.status == 'active' && h.frequency.isScheduledOn(day, anchor: h.createdAt)).toList();
        final doneCount = scheduled.where((h) => (logsByHabit[h.id] ?? []).any((l) => l.occurredOn.year == day.year && l.occurredOn.month == day.month && l.occurredOn.day == day.day && l.status == 'done')).length;

        Color? fill;
        if (scheduled.isNotEmpty) {
          if (doneCount == scheduled.length) {
            fill = AppColors.primary;
          } else if (doneCount > 0) {
            fill = AppColors.secondary.withValues(alpha: 0.4);
          } else if (!day.isAfter(DateTime.now())) {
            fill = AppColors.border;
          }
        }
        final isSelected = day.year == selected.year && day.month == selected.month && day.day == selected.day;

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
                if (fill != null) Container(margin: const EdgeInsets.only(top: 2), width: 6, height: 6, decoration: BoxDecoration(color: fill, shape: BoxShape.circle)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LegendRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: AppSpacing.md,
      children: [
        _LegendItem(color: AppColors.primary, label: l10n.habitCalendarCompleted),
        _LegendItem(color: AppColors.secondary.withValues(alpha: 0.4), label: l10n.habitCalendarPartial),
        _LegendItem(color: AppColors.border, label: l10n.habitCalendarIncomplete),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
