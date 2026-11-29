import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';

/// Real, natively-drawn two-series (systolic + diastolic) line chart over
/// time, built from recorded [BpChartPoint]s only — no fabricated data.
/// Same CustomPainter convention as CycleTrendChart.
class BpChartPoint {
  const BpChartPoint({required this.date, required this.systolic, required this.diastolic});
  final DateTime date;
  final int systolic;
  final int diastolic;
}

class BpLineChart extends StatelessWidget {
  const BpLineChart({super.key, required this.points, this.height = 180});
  final List<BpChartPoint> points;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();
    final allValues = [...points.map((p) => p.systolic), ...points.map((p) => p.diastolic)];
    final maxValue = allValues.reduce((a, b) => a > b ? a : b).toDouble();
    final minValue = allValues.reduce((a, b) => a < b ? a : b).toDouble();
    final axisMax = maxValue + 10;
    final axisMin = (minValue - 10).clamp(0.0, double.infinity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            _LegendDot(color: AppColors.statusNegative, label: 'Systolic'),
            const SizedBox(width: AppSpacing.md),
            const _LegendDot(color: AppColors.primary, label: 'Diastolic'),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: height,
          width: double.infinity,
          child: CustomPaint(
            painter: _BpChartPainter(
              points: points,
              axisMax: axisMax,
              axisMin: axisMin,
              systolicColor: AppColors.statusNegative,
              diastolicColor: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(_shortDate(points.first.date), style: Theme.of(context).textTheme.labelSmall),
            if (points.length > 1) Text(_shortDate(points.last.date), style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ],
    );
  }

  String _shortDate(DateTime d) => '${d.day}/${d.month}';
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _BpChartPainter extends CustomPainter {
  _BpChartPainter({
    required this.points,
    required this.axisMax,
    required this.axisMin,
    required this.systolicColor,
    required this.diastolicColor,
  });

  final List<BpChartPoint> points;
  final double axisMax;
  final double axisMin;
  final Color systolicColor;
  final Color diastolicColor;

  Offset _toOffset(Size size, int index, int value) {
    final range = axisMax - axisMin;
    final x = points.length == 1 ? size.width / 2 : (index / (points.length - 1)) * size.width;
    final y = range == 0 ? size.height / 2 : size.height - ((value - axisMin) / range) * size.height;
    return Offset(x, y);
  }

  void _drawSeries(Canvas canvas, Size size, List<int> values, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final dotPaint = Paint()..color = color;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final offset = _toOffset(size, i, values[i]);
      if (i == 0) {
        path.moveTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    canvas.drawPath(path, paint);
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(_toOffset(size, i, values[i]), 3.5, dotPaint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = size.height * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    _drawSeries(canvas, size, points.map((p) => p.systolic).toList(), systolicColor);
    _drawSeries(canvas, size, points.map((p) => p.diastolic).toList(), diastolicColor);
  }

  @override
  bool shouldRepaint(covariant _BpChartPainter oldDelegate) => oldDelegate.points != points;
}
