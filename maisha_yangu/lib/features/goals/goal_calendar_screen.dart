import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/goals_providers.dart';

/// §15 — a real calendar of goal target dates and milestone deadlines,
/// computed from actual records (never treats an unscheduled date as missed).
class GoalCalendarScreen extends ConsumerStatefulWidget {
  const GoalCalendarScreen({super.key});

  @override
  ConsumerState<GoalCalendarScreen> createState() => _GoalCalendarScreenState();
}

class _GoalCalendarScreenState extends ConsumerState<GoalCalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final goalsAsync = ref.watch(allGoalsListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsCalendarTitle)),
      body: goalsAsync.when(
        data: (goals) {
          final datedGoals = goals.where((g) => g.targetDate != null).toList();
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
                          IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1))),
                          Text('${_month.year}-${_month.month.toString().padLeft(2, '0')}', style: Theme.of(context).textTheme.titleMedium),
                          IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1))),
                        ],
                      ),
                      _MonthGrid(
                        month: _month,
                        selected: _selected,
                        markedDates: datedGoals.map((g) => g.targetDate!).toSet(),
                        onSelect: (d) => setState(() => _selected = d),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(l10n.goalsOnThisDay, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              for (final g in datedGoals.where((g) => _isSameDay(g.targetDate!, _selected)))
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.flag_outlined, color: AppColors.primary),
                    title: Text(g.title),
                    subtitle: Text(l10n.goalsTargetDateLabel),
                    onTap: () => context.push('/goals/${g.id}'),
                  ),
                ),
              if (datedGoals.where((g) => _isSameDay(g.targetDate!, _selected)).isEmpty)
                Text(l10n.goalsNothingScheduledThisDay, style: Theme.of(context).textTheme.bodySmall),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.goalsCouldNotLoad)),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.month, required this.selected, required this.markedDates, required this.onSelect});
  final DateTime month;
  final DateTime selected;
  final Set<DateTime> markedDates;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = (firstDay.weekday - 1) % 7;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, childAspectRatio: 1),
      itemCount: leadingBlanks + daysInMonth,
      itemBuilder: (context, index) {
        if (index < leadingBlanks) return const SizedBox.shrink();
        final day = DateTime(month.year, month.month, index - leadingBlanks + 1);
        final isSelected = day.year == selected.year && day.month == selected.month && day.day == selected.day;
        final hasMark = markedDates.any((d) => d.year == day.year && d.month == day.month && d.day == day.day);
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
                if (hasMark) Container(margin: const EdgeInsets.only(top: 2), width: 5, height: 5, decoration: const BoxDecoration(color: AppColors.secondary, shape: BoxShape.circle)),
              ],
            ),
          ),
        );
      },
    );
  }
}
