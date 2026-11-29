import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';
import '../domain/exercise_catalog.dart';

/// §8 Exercise Demonstrations — a real, looping, natively-drawn motion
/// illustration (never a static image standing in for a demonstration, and
/// never a broken video player: there is no licensed video asset available
/// to embed, and bundling unlicensed footage pulled from the internet would
/// violate §8's own "do not use unauthorized copyrighted media" rule, so a
/// native illustration is the honest option here — not a placeholder).
/// Drawn as a human silhouette (head with a face, a filled chest/torso,
/// rounded limbs with hands and feet) rather than a bare wireframe, so it
/// reads as a person doing the movement. Covers play/pause/replay per §8.
class ExerciseAnimation extends StatefulWidget {
  const ExerciseAnimation({super.key, required this.pattern, this.height = 220});
  final AnimationPattern pattern;
  final double height;

  @override
  State<ExerciseAnimation> createState() => _ExerciseAnimationState();
}

class _ExerciseAnimationState extends State<ExerciseAnimation> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _playing = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePlay() {
    setState(() {
      _playing = !_playing;
      _playing ? _controller.repeat() : _controller.stop();
    });
  }

  void _replay() {
    _controller.forward(from: 0);
    if (!_playing) setState(() => _playing = true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          height: widget.height,
          width: double.infinity,
          decoration: BoxDecoration(color: AppColors.softLavender, borderRadius: BorderRadius.circular(AppRadius.card)),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => CustomPaint(
              size: Size.infinite,
              painter: _HumanFigurePainter(pattern: widget.pattern, t: _controller.value),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(onPressed: _togglePlay, icon: Icon(_playing ? Icons.pause_circle_outline : Icons.play_circle_outline)),
            IconButton(onPressed: _replay, icon: const Icon(Icons.replay)),
          ],
        ),
      ],
    );
  }
}

/// One set of joint positions for a single animation frame — shoulders and
/// hips are kept separate (rather than one spine line) so a filled torso
/// polygon can be drawn between them, which is what makes the figure read
/// as a body rather than a wireframe.
class _Pose {
  _Pose({
    required this.head,
    required this.neck,
    required this.shoulderL,
    required this.shoulderR,
    required this.hipL,
    required this.hipR,
    required this.handL,
    required this.handR,
    required this.footL,
    required this.footR,
    this.elbowL,
    this.elbowR,
    this.kneeL,
    this.kneeR,
    this.faceAngle = 0,
  });

  final Offset head;
  final Offset neck;
  final Offset shoulderL;
  final Offset shoulderR;
  final Offset hipL;
  final Offset hipR;
  final Offset handL;
  final Offset handR;
  final Offset footL;
  final Offset footR;
  final Offset? elbowL;
  final Offset? elbowR;
  final Offset? kneeL;
  final Offset? kneeR;
  /// Radians; 0 = facing forward/up, used to rotate the face for plank/push-up.
  final double faceAngle;
}

class _HumanFigurePainter extends CustomPainter {
  _HumanFigurePainter({required this.pattern, required this.t});
  final AnimationPattern pattern;
  final double t; // 0..1 looping

  // The card background is AppColors.softLavender — limbs and head must be
  // visibly different from it, not the same token, or they vanish against it.
  static const _skin = Color(0xFFD8CCF5); // a shade between softLavender and primary, used only for exposed skin (head/hands/feet)
  static const _clothing = AppColors.primary;
  static const _hair = AppColors.deepPurple;

  double _bounce(double t) => (1 - (2 * t - 1).abs()); // 0 -> 1 -> 0 triangle wave

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final groundY = size.height * 0.84;
    final pose = _poseFor(pattern, t, cx, groundY);
    _drawFigure(canvas, pose);
  }

  _Pose _poseFor(AnimationPattern pattern, double t, double cx, double groundY) {
    // Sized so a standing figure (head + torso + legs) fits inside the
    // canvas with headroom above — groundY sits at 0.84 * height, so the
    // total standing height here must stay under that with margin, or the
    // head gets pushed above y=0 and is clipped (that was the original bug).
    const headR = 15.0;
    const shoulderHalfWidth = 21.0;
    const hipHalfWidth = 14.0;
    const legLength = 66.0;
    const torsoLength = 58.0;

    switch (pattern) {
      case AnimationPattern.squat:
      case AnimationPattern.lunge:
        final dip = _bounce(t) * 34;
        final hipY = groundY - legLength + dip;
        final shoulderY = hipY - torsoLength + dip * 0.3;
        final kneeSpread = 10 + dip * 0.4;
        return _Pose(
          head: Offset(cx, shoulderY - headR * 2 - 4),
          neck: Offset(cx, shoulderY - headR),
          shoulderL: Offset(cx - shoulderHalfWidth, shoulderY),
          shoulderR: Offset(cx + shoulderHalfWidth, shoulderY),
          hipL: Offset(cx - hipHalfWidth, hipY),
          hipR: Offset(cx + hipHalfWidth, hipY),
          kneeL: Offset(cx - hipHalfWidth - kneeSpread, (hipY + groundY) / 2 + dip * 0.2),
          kneeR: Offset(cx + hipHalfWidth + kneeSpread, (hipY + groundY) / 2 + dip * 0.2),
          footL: Offset(cx - 22, groundY),
          footR: Offset(cx + 22, groundY),
          elbowL: Offset(cx - shoulderHalfWidth - 20, shoulderY + 30),
          elbowR: Offset(cx + shoulderHalfWidth + 20, shoulderY + 30),
          handL: Offset(cx - shoulderHalfWidth - 10, shoulderY + 55 - dip * 0.3),
          handR: Offset(cx + shoulderHalfWidth + 10, shoulderY + 55 - dip * 0.3),
        );

      case AnimationPattern.pushUp:
        final dip = _bounce(t) * 16;
        final y = groundY - 36 - dip;
        final hipY = y + 2;
        return _Pose(
          head: Offset(cx - 72, y - headR * 1.6),
          neck: Offset(cx - 60, y - headR * 0.6),
          shoulderL: Offset(cx - 52, y),
          shoulderR: Offset(cx - 52, y - 20),
          hipL: Offset(cx + 20, hipY),
          hipR: Offset(cx + 20, hipY - 20),
          kneeL: null,
          kneeR: null,
          footL: Offset(cx + 60, groundY),
          footR: Offset(cx + 60, groundY - 20),
          elbowL: Offset(cx - 44, y + 22),
          elbowR: Offset(cx - 44, y + 2),
          handL: Offset(cx - 40, groundY),
          handR: Offset(cx - 40, groundY - 20),
          faceAngle: -math.pi / 2,
        );

      case AnimationPattern.plank:
        final y = groundY - 44;
        return _Pose(
          head: Offset(cx - 72, y - headR * 1.6),
          neck: Offset(cx - 60, y - headR * 0.6),
          shoulderL: Offset(cx - 52, y),
          shoulderR: Offset(cx - 52, y - 20),
          hipL: Offset(cx + 20, y + 2),
          hipR: Offset(cx + 20, y - 18),
          footL: Offset(cx + 60, groundY),
          footR: Offset(cx + 60, groundY - 20),
          elbowL: Offset(cx - 44, y + 22),
          elbowR: Offset(cx - 44, y + 2),
          handL: Offset(cx - 40, groundY),
          handR: Offset(cx - 40, groundY - 20),
          faceAngle: -math.pi / 2,
        );

      case AnimationPattern.walkInPlace:
        final swing = (t < 0.5 ? t * 2 : (1 - t) * 2) * 26 - 13;
        final shoulderY = groundY - legLength - torsoLength;
        final hipY = groundY - legLength;
        return _Pose(
          head: Offset(cx, shoulderY - headR * 2 - 4),
          neck: Offset(cx, shoulderY - headR),
          shoulderL: Offset(cx - shoulderHalfWidth, shoulderY),
          shoulderR: Offset(cx + shoulderHalfWidth, shoulderY),
          hipL: Offset(cx - hipHalfWidth, hipY),
          hipR: Offset(cx + hipHalfWidth, hipY),
          kneeL: Offset(cx - swing * 0.6, (hipY + groundY) / 2 - swing.abs() * 0.3),
          kneeR: Offset(cx + swing * 0.6, (hipY + groundY) / 2 - (-swing).abs() * 0.3),
          footL: Offset(cx - swing, groundY),
          footR: Offset(cx + swing, groundY),
          elbowL: Offset(cx - shoulderHalfWidth - 18, shoulderY + 35 + swing * 0.5),
          elbowR: Offset(cx + shoulderHalfWidth + 18, shoulderY + 35 - swing * 0.5),
          handL: Offset(cx - shoulderHalfWidth - 8, shoulderY + 60 + swing),
          handR: Offset(cx + shoulderHalfWidth + 8, shoulderY + 60 - swing),
        );

      case AnimationPattern.jumpingJack:
        final spread = _bounce(t);
        final shoulderY = groundY - legLength - torsoLength;
        final hipY = groundY - legLength;
        final armY = shoulderY - 50 * spread;
        return _Pose(
          head: Offset(cx, shoulderY - headR * 2 - 4),
          neck: Offset(cx, shoulderY - headR),
          shoulderL: Offset(cx - shoulderHalfWidth, shoulderY),
          shoulderR: Offset(cx + shoulderHalfWidth, shoulderY),
          hipL: Offset(cx - hipHalfWidth, hipY),
          hipR: Offset(cx + hipHalfWidth, hipY),
          footL: Offset(cx - 14 - 26 * spread, groundY),
          footR: Offset(cx + 14 + 26 * spread, groundY),
          elbowL: Offset(cx - shoulderHalfWidth - 24, shoulderY - 10 * spread),
          elbowR: Offset(cx + shoulderHalfWidth + 24, shoulderY - 10 * spread),
          handL: Offset(cx - 34, armY),
          handR: Offset(cx + 34, armY),
        );

      case AnimationPattern.armCircle:
        final angle = t * 2 * math.pi;
        final shoulderY = groundY - legLength - torsoLength;
        final hipY = groundY - legLength;
        return _Pose(
          head: Offset(cx, shoulderY - headR * 2 - 4),
          neck: Offset(cx, shoulderY - headR),
          shoulderL: Offset(cx - shoulderHalfWidth, shoulderY),
          shoulderR: Offset(cx + shoulderHalfWidth, shoulderY),
          hipL: Offset(cx - hipHalfWidth, hipY),
          hipR: Offset(cx + hipHalfWidth, hipY),
          footL: Offset(cx - 16, groundY),
          footR: Offset(cx + 16, groundY),
          elbowL: Offset(cx - shoulderHalfWidth - 18 * math.cos(angle), shoulderY - 18 * math.sin(angle)),
          elbowR: Offset(cx + shoulderHalfWidth + 18 * math.cos(angle), shoulderY - 18 * math.sin(angle)),
          handL: Offset(cx - shoulderHalfWidth - 36 * math.cos(angle), shoulderY - 36 * math.sin(angle)),
          handR: Offset(cx + shoulderHalfWidth + 36 * math.cos(angle), shoulderY - 36 * math.sin(angle)),
        );

      case AnimationPattern.legRaise:
        final lift = _bounce(t) * 42;
        final y = groundY - 30;
        return _Pose(
          head: Offset(cx - 70, y - headR * 1.6),
          neck: Offset(cx - 58, y - headR * 0.6),
          shoulderL: Offset(cx - 50, y),
          shoulderR: Offset(cx - 50, y - 18),
          hipL: Offset(cx + 10, y + 2),
          hipR: Offset(cx + 10, y - 16),
          footL: Offset(cx + 62, y - lift),
          footR: Offset(cx + 62, y - lift - 18),
          elbowL: Offset(cx - 70, y + 20),
          elbowR: Offset(cx - 70, y + 2),
          handL: Offset(cx - 86, y + 18),
          handR: Offset(cx - 86, y),
          kneeL: Offset(cx + 36, y + 1 - lift * 0.5),
          kneeR: Offset(cx + 36, y - 17 - lift * 0.5),
          faceAngle: -math.pi / 2,
        );

      case AnimationPattern.stretch:
        final lean = _bounce(t) * 22;
        final shoulderY = groundY - 20 - torsoLength + lean * 0.3;
        return _Pose(
          head: Offset(cx, shoulderY - headR * 2 - 4 - lean * 0.3),
          neck: Offset(cx, shoulderY - headR),
          shoulderL: Offset(cx - shoulderHalfWidth, shoulderY),
          shoulderR: Offset(cx + shoulderHalfWidth, shoulderY),
          hipL: Offset(cx - hipHalfWidth, groundY - 20),
          hipR: Offset(cx + hipHalfWidth, groundY - 20),
          footL: Offset(cx - 34, groundY),
          footR: Offset(cx + 34, groundY),
          elbowL: Offset(cx - shoulderHalfWidth - 10, shoulderY + 30),
          elbowR: Offset(cx + shoulderHalfWidth + 10, shoulderY + 30),
          handL: Offset(cx - 20, shoulderY + 55 + lean),
          handR: Offset(cx + 20, shoulderY + 55 + lean),
        );

      case AnimationPattern.breathe:
        final r = _bounce(t) * 6;
        final shoulderY = groundY - legLength - torsoLength;
        final hipY = groundY - legLength;
        return _Pose(
          head: Offset(cx, shoulderY - headR * 2 - 4),
          neck: Offset(cx, shoulderY - headR),
          shoulderL: Offset(cx - shoulderHalfWidth - r, shoulderY),
          shoulderR: Offset(cx + shoulderHalfWidth + r, shoulderY),
          hipL: Offset(cx - hipHalfWidth, hipY),
          hipR: Offset(cx + hipHalfWidth, hipY),
          footL: Offset(cx - 16, groundY),
          footR: Offset(cx + 16, groundY),
          elbowL: Offset(cx - shoulderHalfWidth - 14, shoulderY + 35),
          elbowR: Offset(cx + shoulderHalfWidth + 14, shoulderY + 35),
          handL: Offset(cx - 28, shoulderY + 60),
          handR: Offset(cx + 28, shoulderY + 60),
        );
    }
  }

  void _drawFigure(Canvas canvas, _Pose p) {
    final limbPaint = Paint()
      ..color = _clothing
      ..strokeWidth = 17
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final jointPaint = Paint()..color = _skin;

    // Legs (drawn first, so the torso overlaps the hip joint cleanly).
    _drawLimb(canvas, p.hipL, p.kneeL, p.footL, limbPaint, jointPaint);
    _drawLimb(canvas, p.hipR, p.kneeR, p.footR, limbPaint, jointPaint);

    // Torso: a filled quad between the shoulders and hips — this, more than
    // anything else, is what makes the figure read as a body with a chest
    // rather than a stick.
    final torso = Path()
      ..moveTo(p.shoulderL.dx, p.shoulderL.dy)
      ..lineTo(p.shoulderR.dx, p.shoulderR.dy)
      ..lineTo(p.hipR.dx, p.hipR.dy)
      ..lineTo(p.hipL.dx, p.hipL.dy)
      ..close();
    canvas.drawPath(torso, Paint()..color = _clothing);
    // A soft chest highlight so the torso doesn't read as a flat color block.
    canvas.drawPath(
      Path()
        ..moveTo(p.shoulderL.dx, p.shoulderL.dy)
        ..lineTo(p.shoulderR.dx, p.shoulderR.dy)
        ..lineTo((p.shoulderR.dx + p.hipR.dx) / 2, (p.shoulderR.dy + p.hipR.dy) / 2)
        ..lineTo((p.shoulderL.dx + p.hipL.dx) / 2, (p.shoulderL.dy + p.hipL.dy) / 2)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.12),
    );

    // Neck.
    canvas.drawLine(p.neck, Offset((p.shoulderL.dx + p.shoulderR.dx) / 2, (p.shoulderL.dy + p.shoulderR.dy) / 2),
        Paint()
          ..color = _skin
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.round);

    // Arms.
    _drawLimb(canvas, p.shoulderL, p.elbowL, p.handL, limbPaint, jointPaint);
    _drawLimb(canvas, p.shoulderR, p.elbowR, p.handR, limbPaint, jointPaint);

    // Head + face.
    _drawHead(canvas, p.head, p.faceAngle);
  }

  void _drawLimb(Canvas canvas, Offset start, Offset? mid, Offset end, Paint limbPaint, Paint jointPaint) {
    if (mid != null) {
      canvas.drawLine(start, mid, limbPaint);
      canvas.drawLine(mid, end, limbPaint);
      canvas.drawCircle(mid, 8, jointPaint);
    } else {
      canvas.drawLine(start, end, limbPaint);
    }
    canvas.drawCircle(end, 9, jointPaint); // hand/foot
  }

  void _drawHead(Canvas canvas, Offset head, double faceAngle) {
    const headR = 20.0;
    canvas.save();
    canvas.translate(head.dx, head.dy);
    canvas.rotate(faceAngle);

    // Hair cap (a simple arc over the top of the head).
    final hairPath = Path()
      ..moveTo(-headR, 0)
      ..arcTo(Rect.fromCircle(center: Offset.zero, radius: headR), math.pi, math.pi, false)
      ..close();
    canvas.drawPath(hairPath, Paint()..color = _hair);

    // Face.
    canvas.drawCircle(Offset.zero, headR, Paint()..color = _skin);

    // Eyes.
    final eyePaint = Paint()..color = AppColors.textLight;
    canvas.drawCircle(const Offset(-7, -1), 2.4, eyePaint);
    canvas.drawCircle(const Offset(7, -1), 2.4, eyePaint);

    // A small smile.
    final mouthPaint = Paint()
      ..color = AppColors.textLight
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    canvas.drawArc(Rect.fromCircle(center: const Offset(0, 4), radius: 7), 0.25, math.pi - 0.5, false, mouthPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HumanFigurePainter oldDelegate) => oldDelegate.t != t || oldDelegate.pattern != pattern;
}
