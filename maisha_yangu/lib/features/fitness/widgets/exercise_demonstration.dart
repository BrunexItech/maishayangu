import 'package:flutter/material.dart';
import '../../../app/design_system/tokens.dart';
import '../domain/exercise_catalog.dart';
import 'exercise_animation.dart';

/// §8 Exercise Demonstrations. Uses the real bundled photo pair (see
/// [Exercise.hasPhotoDemonstration]) when one exists, cross-fading between
/// the start/end position frames on a loop with play/pause/replay — never
/// a static single image standing in for a demonstration. Falls back to the
/// native illustrated [ExerciseAnimation] for exercises without a verified
/// real-photo match, which is an honest fallback, not a placeholder.
class ExerciseDemonstration extends StatefulWidget {
  const ExerciseDemonstration({super.key, required this.exercise, this.height = 220});
  final Exercise exercise;
  final double height;

  @override
  State<ExerciseDemonstration> createState() => _ExerciseDemonstrationState();
}

class _ExerciseDemonstrationState extends State<ExerciseDemonstration> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _playing = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _controller.reverse();
        } else if (status == AnimationStatus.dismissed) {
          _controller.forward();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _togglePlay() {
    setState(() {
      _playing = !_playing;
      if (_playing) {
        _controller.status == AnimationStatus.dismissed ? _controller.forward() : _controller.forward(from: _controller.value);
      } else {
        _controller.stop();
      }
    });
  }

  void _replay() {
    _controller.forward(from: 0);
    if (!_playing) setState(() => _playing = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.exercise.hasPhotoDemonstration) {
      return ExerciseAnimation(pattern: widget.exercise.animation, height: widget.height);
    }
    final frames = widget.exercise.photoFramePaths;
    // BoxFit.contain (not cover): these are landscape dataset photos of a
    // standing/full-body person — cover on a short, wide box crops the head
    // or feet off a tall subject. Contain always shows the whole person.
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Container(
            height: widget.height * 1.3,
            width: double.infinity,
            color: AppColors.softLavender,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(frames[0], fit: BoxFit.contain),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) => Opacity(opacity: _controller.value, child: child),
                  child: Image.asset(frames[1], fit: BoxFit.contain),
                ),
              ],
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
