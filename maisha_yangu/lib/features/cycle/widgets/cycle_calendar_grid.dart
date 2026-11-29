import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';
import '../../../app/localization/app_localizations.dart';
import '../domain/cycle_prediction.dart';
import 'cycle_legend.dart';

/// §6/§15.3 — the real, interactive, data-driven calendar shared by the
/// Cycle Overview preview and the dedicated Cycle Calendar screen. Every
/// indicator comes from [categorizeCycleDay] against the caller's own
/// [loggedPeriods]/[prediction] — never a static grid.
class CycleCalendarGrid extends StatelessWidget {
  const CycleCalendarGrid({
    super.key,
    required this.month,
    required this.loggedPeriods,
    required this.prediction,
    required this.onPreviousMonth,
    required this.onNextMonth,
    this.onDayTap,
    this.selectedDate,
    this.daysWithEntries = const {},
    this.showLegend = true,
  });

  final DateTime month;
  final List<PeriodRange> loggedPeriods;
  final CyclePrediction prediction;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime>? onDayTap;
  final DateTime? selectedDate;
  final Set<DateTime> daysWithEntries;
  final bool showLegend;

  static const _weekdayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  static const _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  Color _backgroundFor(CycleDayCategory category) {
    switch (category) {
      case CycleDayCategory.period:
        return AppColors.periodIndicator;
      case CycleDayCategory.predictedPeriod:
        return AppColors.predictedPeriod;
      case CycleDayCategory.ovulation:
        return AppColors.ovulationHighlight;
      case CycleDayCategory.fertile:
        return AppColors.fertileWindow;
      case CycleDayCategory.none:
        return Colors.transparent;
    }
  }

  bool _hasEntry(DateTime day) => daysWithEntries.any((d) => d.year == day.year && d.month == day.month && d.day == day.day);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final firstOfMonth = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday % 7;
    final today = DateTime.now();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: const Icon(Icons.chevron_left), tooltip: l10n.cycleCalendarPreviousMonth, onPressed: onPreviousMonth),
                Text('${_monthNames[month.month - 1]} ${month.year}', style: Theme.of(context).textTheme.titleMedium),
                IconButton(icon: const Icon(Icons.chevron_right), tooltip: l10n.cycleCalendarNextMonth, onPressed: onNextMonth),
              ],
            ),
            Row(
              children: [
                for (final label in _weekdayLabels)
                  Expanded(child: Center(child: Text(label, style: Theme.of(context).textTheme.labelSmall))),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7),
              itemCount: leadingBlanks + daysInMonth,
              itemBuilder: (context, index) {
                if (index < leadingBlanks) return const SizedBox.shrink();
                final day = DateTime(month.year, month.month, index - leadingBlanks + 1);
                final category = categorizeCycleDay(day, loggedPeriods: loggedPeriods, prediction: prediction);
                final isToday = day.year == today.year && day.month == today.month && day.day == today.day;
                final isSelected = selectedDate != null && day.year == selectedDate!.year && day.month == selectedDate!.month && day.day == selectedDate!.day;
                final isOvulation = category == CycleDayCategory.ovulation;
                final background = _backgroundFor(category);
                final onColor = category == CycleDayCategory.period || category == CycleDayCategory.ovulation ? Colors.white : AppColors.textLight;

                return InkWell(
                  onTap: onDayTap == null ? null : () => onDayTap!(day),
                  borderRadius: BorderRadius.circular(999),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Container(
                      decoration: BoxDecoration(
                        color: background,
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(color: colorScheme.primary, width: 2.5)
                            : (isToday ? Border.all(color: colorScheme.primary, width: 1.5) : null),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          isOvulation
                              ? Icon(Icons.circle, size: 8, color: onColor)
                              : Text(
                                  '${day.day}',
                                  style: TextStyle(color: category == CycleDayCategory.none ? null : onColor, fontWeight: isToday ? FontWeight.bold : null),
                                ),
                          if (_hasEntry(day))
                            Positioned(
                              bottom: 2,
                              child: Container(width: 4, height: 4, decoration: BoxDecoration(color: colorScheme.secondary, shape: BoxShape.circle)),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            if (showLegend) ...[
              const SizedBox(height: AppSpacing.md),
              const CycleLegend(),
            ],
          ],
        ),
      ),
    );
  }
}
