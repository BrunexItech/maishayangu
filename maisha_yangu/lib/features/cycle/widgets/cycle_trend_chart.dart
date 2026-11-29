import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';

/// §10.2/§15.5 — a real, mobile-friendly bar chart for cycle-length and
/// period-duration trends. Drawn natively (no screenshot, no fabricated
/// data: every bar is one of [values]) per §15.7's "use native drawing...
/// where a charting library isn't warranted."
class CycleTrendChart extends StatelessWidget {
  const CycleTrendChart({
    super.key,
    required this.values,
    required this.labels,
    required this.unitLabel,
    this.barColor,
    this.averageValue,
    this.height = 160,
  });

  final List<int> values;
  final List<String> labels;
  final String unitLabel;
  final Color? barColor;
  final double? averageValue;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    final colorScheme = Theme.of(context).colorScheme;
    final maxValue = values.reduce((a, b) => a > b ? a : b).toDouble();
    final minValue = values.reduce((a, b) => a < b ? a : b).toDouble();
    // Axis never starts exactly at the data's own min/max — a hair of
    // headroom keeps bars from looking clipped at the chart edges.
    final axisMax = maxValue * 1.15;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${axisMax.round()} $unitLabel', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
            Text('0 $unitLabel', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
          ],
        ),
        SizedBox(
          height: height,
          child: CustomPaint(
            painter: _TrendChartPainter(
              values: values,
              axisMax: axisMax,
              barColor: barColor ?? colorScheme.primary,
              averageValue: averageValue,
              averageColor: colorScheme.secondary,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < values.length; i++)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Tooltip(message: '${values[i]} $unitLabel', child: const SizedBox(height: double.infinity)),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            for (final label in labels)
              Expanded(child: Text(label, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall)),
          ],
        ),
        if (minValue != maxValue) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${minValue.round()}–${maxValue.round()} $unitLabel range',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }
}

class _TrendChartPainter extends CustomPainter {
  _TrendChartPainter({required this.values, required this.axisMax, required this.barColor, this.averageValue, required this.averageColor});

  final List<int> values;
  final double axisMax;
  final Color barColor;
  final double? averageValue;
  final Color averageColor;

  @override
  void paint(Canvas canvas, Size size) {
    final barWidth = size.width / values.length;
    final barPaint = Paint()..color = barColor;

    for (var i = 0; i < values.length; i++) {
      final barHeight = axisMax == 0 ? 0.0 : (values[i] / axisMax) * size.height;
      final rect = RRect.fromLTRBAndCorners(
        i * barWidth + barWidth * 0.18,
        size.height - barHeight,
        (i + 1) * barWidth - barWidth * 0.18,
        size.height,
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      canvas.drawRRect(rect, barPaint);
    }

    if (averageValue != null && axisMax > 0) {
      final y = size.height - (averageValue! / axisMax) * size.height;
      final linePaint = Paint()
        ..color = averageColor
        ..strokeWidth = 1.5;
      const dashWidth = 5.0;
      var startX = 0.0;
      while (startX < size.width) {
        canvas.drawLine(Offset(startX, y), Offset(startX + dashWidth, y), linePaint);
        startX += dashWidth * 2;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) => oldDelegate.values != values || oldDelegate.axisMax != axisMax;
}
