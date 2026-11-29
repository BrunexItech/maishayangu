import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';

/// Real, natively-drawn weekly exercise-minutes bar chart, built only from
/// recorded workout sessions (same CustomPainter convention as
/// CycleTrendChart/BpLineChart).
class WeeklyMinutesChart extends StatelessWidget {
  const WeeklyMinutesChart({super.key, required this.minutesByWeek, this.height = 140});
  final Map<DateTime, int> minutesByWeek;
  final double height;

  @override
  Widget build(BuildContext context) {
    final weeks = minutesByWeek.keys.toList()..sort();
    final values = weeks.map((w) => minutesByWeek[w]!).toList();
    final maxValue = values.isEmpty ? 0 : values.reduce((a, b) => a > b ? a : b);
    final axisMax = maxValue == 0 ? 1.0 : maxValue * 1.2;

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final week in weeks)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Tooltip(
                  message: '${minutesByWeek[week]} min',
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text('${minutesByWeek[week]}', style: Theme.of(context).textTheme.labelSmall),
                      const SizedBox(height: 2),
                      Container(
                        height: (minutesByWeek[week]! / axisMax) * (height - 40),
                        decoration: BoxDecoration(
                          color: AppColors.secondary,
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('${week.day}/${week.month}', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
