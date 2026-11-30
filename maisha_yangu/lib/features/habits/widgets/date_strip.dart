import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';

/// §6 "a horizontally scrollable seven-day date selector... must not be
/// decorative" — selecting a date actually changes what the overview shows.
class DateStrip extends StatelessWidget {
  const DateStrip({super.key, required this.selectedDate, required this.onSelect});
  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
    final days = List.generate(7, (i) => DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day + i));
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return SizedBox(
      height: 72,
      child: Row(
        children: [
          for (var i = 0; i < days.length; i++)
            Expanded(
              child: _DayTile(
                label: labels[i],
                date: days[i],
                isToday: _isSameDay(days[i], today),
                isSelected: _isSameDay(days[i], selectedDate),
                onTap: () => onSelect(days[i]),
              ),
            ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

class _DayTile extends StatelessWidget {
  const _DayTile({required this.label, required this.date, required this.isToday, required this.isSelected, required this.onTap});
  final String label;
  final DateTime date;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.control),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: isSelected ? AppColors.softLavender : AppColors.card(context),
            borderRadius: BorderRadius.circular(AppRadius.control),
            border: Border.all(color: isSelected ? AppColors.primary : AppColors.borderFor(context)),
          ),
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label, style: TextStyle(fontSize: 12, color: isSelected ? AppColors.deepPurple : AppColors.textSecondaryFor(context))),
              const SizedBox(height: 4),
              Text(
                '${date.day}',
                style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? AppColors.deepPurple : AppColors.textPrimary(context)),
              ),
              if (isToday) Container(margin: const EdgeInsets.only(top: 2), width: 4, height: 4, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
            ],
          ),
        ),
      ),
    );
  }
}
