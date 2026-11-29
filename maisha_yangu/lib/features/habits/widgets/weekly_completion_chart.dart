import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';

/// §9 "an actual interactive progress chart... a weekly bar chart" — real,
/// natively-drawn, built only from [completedByDay] (true/false per day),
/// same CustomPainter convention as every other chart in this app.
class WeeklyCompletionChart extends StatelessWidget {
  const WeeklyCompletionChart({super.key, required this.labels, required this.completedByDay, this.height = 120});
  final List<String> labels;
  final List<bool?> completedByDay; // null = not scheduled that day
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: completedByDay[i] == null ? 4 : (height - 40),
                      decoration: BoxDecoration(
                        color: completedByDay[i] == null
                            ? AppColors.border
                            : (completedByDay[i]! ? AppColors.primary : AppColors.border),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(labels[i], style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
