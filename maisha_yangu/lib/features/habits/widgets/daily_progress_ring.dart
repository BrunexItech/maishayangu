import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';

/// §6 "the progress ring must be an actual functional UI component" —
/// natively drawn, same CustomPainter convention as every other chart in
/// this app, never a static image.
class DailyProgressRing extends StatelessWidget {
  const DailyProgressRing({super.key, required this.fraction, this.size = 64});
  final double fraction; // 0..1
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size(size, size), painter: _RingPainter(fraction: fraction.clamp(0, 1))),
          Text('${(fraction.clamp(0, 1) * 100).round()}%', style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.fraction});
  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 5;
    final trackPaint = Paint()
      ..color = AppColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7;
    canvas.drawCircle(center, radius, trackPaint);

    final progressPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    const startAngle = -3.14159 / 2;
    final sweep = 2 * 3.14159 * fraction;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), startAngle, sweep, false, progressPaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) => oldDelegate.fraction != fraction;
}
