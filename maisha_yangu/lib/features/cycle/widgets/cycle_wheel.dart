import 'dart:math';
import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';
import '../../../app/localization/app_localizations.dart';
import '../domain/cycle_prediction.dart';
import 'cycle_phase_colors.dart';

/// §4.2/§15.1 — the mandatory circular donut-style cycle wheel. A real,
/// dynamic, data-driven visualization: every segment boundary and the
/// center text come from [phaseInfo] (itself computed by
/// `computeCyclePhaseInfo`), never a static image or hardcoded progress bar.
///
/// When [phaseInfo] is null (no period ever logged — §4.11), this renders
/// the plain educational placeholder ring described in §4.5/§9.5 instead of
/// fabricating a personal position.
class CycleWheel extends StatefulWidget {
  const CycleWheel({super.key, required this.phaseInfo, this.size = 220});

  final CyclePhaseInfo? phaseInfo;
  final double size;

  @override
  State<CycleWheel> createState() => _CycleWheelState();
}

class _CycleWheelState extends State<CycleWheel> {
  CyclePhase? _tappedPhase;

  List<_WheelSegment> _segments(CyclePhaseInfo info) {
    final total = info.totalCycleLengthDays;
    final segments = <_WheelSegment>[];

    void addSegment(CyclePhase phase, int startDay, int endDay) {
      if (endDay < startDay) return;
      final startAngle = -pi / 2 + 2 * pi * (startDay - 1) / total;
      // Ovulation is a single day (§15.1) but needs a minimum visible sweep.
      final rawSweep = 2 * pi * (endDay - startDay + 1) / total;
      final sweep = phase == CyclePhase.ovulation ? max(rawSweep, 2 * pi * 0.025) : rawSweep;
      segments.add(_WheelSegment(phase: phase, startAngle: startAngle, sweepAngle: sweep));
    }

    addSegment(CyclePhase.menstrual, 1, info.periodLengthDays);
    addSegment(CyclePhase.follicular, info.periodLengthDays + 1, info.ovulationDay - 1);
    addSegment(CyclePhase.ovulation, info.ovulationDay, info.ovulationDay);
    addSegment(CyclePhase.luteal, info.ovulationDay + 1, total);
    return segments;
  }

  CyclePhase? _phaseForDay(CyclePhaseInfo info, int day) {
    if (day <= info.periodLengthDays) return CyclePhase.menstrual;
    if (day == info.ovulationDay) return CyclePhase.ovulation;
    if (day < info.ovulationDay) return CyclePhase.follicular;
    return CyclePhase.luteal;
  }

  void _handleTapUp(TapUpDetails details, Size size) {
    final info = widget.phaseInfo;
    if (info == null) return;
    final center = Offset(size.width / 2, size.height / 2);
    final vector = details.localPosition - center;
    final radius = size.shortestSide / 2;
    // Only the ring band itself is tappable, not the center text or outside.
    if (vector.distance < radius * 0.62 || vector.distance > radius * 1.05) return;
    var angle = atan2(vector.dy, vector.dx) + pi / 2;
    if (angle < 0) angle += 2 * pi;
    final day = ((angle / (2 * pi)) * info.totalCycleLengthDays).ceil().clamp(1, info.totalCycleLengthDays);
    setState(() {
      final tapped = _phaseForDay(info, day);
      _tappedPhase = _tappedPhase == tapped ? null : tapped;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final info = widget.phaseInfo;

    if (info == null) {
      return _PlaceholderWheel(size: widget.size, message: l10n.cycleWheelNoDataYet);
    }

    final segments = _segments(info);
    final todayAngle = -pi / 2 + 2 * pi * (info.cycleDayForWheel - 1) / info.totalCycleLengthDays;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTapUp: (details) => _handleTapUp(details, Size(widget.size, widget.size)),
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: CustomPaint(
              painter: _CycleWheelPainter(
                segments: segments,
                todayAngle: todayAngle,
                strokeWidth: widget.size * 0.11,
                highlightPhase: _tappedPhase,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.cycleWheelCycleDay.toUpperCase(), style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.textSecondaryFor(context))),
                    Text(
                      '${info.cycleDay}',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary(context)),
                    ),
                    Text(
                      labelForCyclePhase(_tappedPhase ?? info.phase, l10n),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(color: colorForCyclePhase(_tappedPhase ?? info.phase), fontWeight: FontWeight.bold),
                    ),
                    if (!info.hasPersonalData) ...[
                      const SizedBox(height: 2),
                      Text(l10n.cycleWheelGenericEstimate, textAlign: TextAlign.center, style: Theme.of(context).textTheme.labelSmall),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_tappedPhase != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _phaseExplanation(l10n, _tappedPhase!),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }

  String _phaseExplanation(AppLocalizations l10n, CyclePhase phase) {
    switch (phase) {
      case CyclePhase.menstrual:
        return l10n.cyclePhaseMenstrualExplanation;
      case CyclePhase.follicular:
        return l10n.cyclePhaseFollicularExplanation;
      case CyclePhase.ovulation:
        return l10n.cyclePhaseOvulationExplanation;
      case CyclePhase.luteal:
        return l10n.cyclePhaseLutealExplanation;
    }
  }
}

class _WheelSegment {
  const _WheelSegment({required this.phase, required this.startAngle, required this.sweepAngle});
  final CyclePhase phase;
  final double startAngle;
  final double sweepAngle;
}

class _CycleWheelPainter extends CustomPainter {
  _CycleWheelPainter({required this.segments, required this.todayAngle, required this.strokeWidth, this.highlightPhase});

  final List<_WheelSegment> segments;
  final double todayAngle;
  final double strokeWidth;
  final CyclePhase? highlightPhase;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    for (final segment in segments) {
      final isHighlighted = highlightPhase == segment.phase;
      final paint = Paint()
        ..color = colorForCyclePhase(segment.phase)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isHighlighted ? strokeWidth + 8 : strokeWidth
        ..strokeCap = StrokeCap.butt;
      // A hair-line gap between segments keeps the boundaries legible
      // instead of one solid ring (§2.2 "do not rely on color alone").
      const gap = 0.025;
      canvas.drawArc(rect, segment.startAngle + gap, segment.sweepAngle - gap * 2, false, paint);
    }

    final markerPos = center + Offset(cos(todayAngle), sin(todayAngle)) * radius;
    canvas.drawCircle(markerPos, strokeWidth / 2 + 4, Paint()..color = Colors.white);
    canvas.drawCircle(
      markerPos,
      strokeWidth / 2 + 4,
      Paint()
        ..color = AppColors.textLight
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _CycleWheelPainter oldDelegate) {
    return oldDelegate.todayAngle != todayAngle ||
        oldDelegate.highlightPhase != highlightPhase ||
        oldDelegate.segments.length != segments.length;
  }
}

class _PlaceholderWheel extends StatelessWidget {
  const _PlaceholderWheel({required this.size, required this.message});
  final double size;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: 1,
                  strokeWidth: size * 0.11,
                  color: AppColors.borderFor(context),
                ),
              ),
              Icon(Icons.water_drop_outlined, size: size * 0.22, color: AppColors.textSecondaryFor(context)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
