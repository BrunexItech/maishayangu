import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../core/database/app_database.dart';
import 'data/fitness_providers.dart';
import 'domain/exercise_catalog.dart';
import 'widgets/exercise_demonstration.dart';

/// Active Workout (§10): current exercise + demonstration, current set,
/// reps/duration, a working rest timer, progress, pause/resume/skip/finish.
/// Large touch targets, one primary action visible at a time.
class ActiveWorkoutScreen extends ConsumerStatefulWidget {
  const ActiveWorkoutScreen({super.key, required this.sessionId});
  final String sessionId;

  @override
  ConsumerState<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends ConsumerState<ActiveWorkoutScreen> {
  List<WorkoutPlanExercise> _exercises = [];
  int _index = 0;
  bool _loaded = false;
  bool _resting = false;
  int _secondsLeft = 0;
  Timer? _timer;
  final DateTime _startedAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = ref.read(fitnessRepositoryProvider);
    final session = await repo.getSession(widget.sessionId);
    final exercises = session.planId != null ? await repo.listPlanExercises(session.planId!) : <WorkoutPlanExercise>[];
    if (!mounted) return;
    setState(() {
      _exercises = exercises;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startRest(int seconds) {
    if (seconds <= 0) {
      _next();
      return;
    }
    setState(() {
      _resting = true;
      _secondsLeft = seconds;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) {
        timer.cancel();
        setState(() => _resting = false);
      }
    });
  }

  Future<void> _completeCurrent() async {
    final current = _exercises[_index];
    await ref.read(fitnessRepositoryProvider).recordExerciseCompletion(
          widget.sessionId,
          exerciseId: current.exerciseId,
          setsCompleted: current.sets,
          repsCompleted: current.reps,
          durationSecondsCompleted: current.durationSeconds,
        );
    _startRest(current.restSeconds ?? 0);
  }

  void _next() {
    if (_index >= _exercises.length - 1) {
      _finish(completed: true);
      return;
    }
    setState(() => _index++);
  }

  void _previous() {
    if (_index > 0) setState(() => _index--);
  }

  Future<void> _finish({required bool completed}) async {
    final duration = DateTime.now().difference(_startedAt);
    await ref.read(fitnessRepositoryProvider).finishSession(widget.sessionId, status: completed ? 'completed' : 'abandoned', duration: duration);
    invalidateAllFitnessData(ref);
    if (mounted) context.pushReplacement('/fitness/workout/completion', extra: widget.sessionId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_loaded) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_exercises.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.fitnessActiveWorkoutTitle)),
        body: Center(
          child: FilledButton(onPressed: () => _finish(completed: true), child: Text(l10n.fitnessFinishWorkout)),
        ),
      );
    }
    final current = _exercises[_index];
    final exercise = findExercise(current.exerciseId);

    return Scaffold(
      appBar: AppBar(
        title: Text('${_index + 1}/${_exercises.length}'),
        actions: [TextButton(onPressed: () => _finish(completed: false), child: Text(l10n.fitnessFinishWorkout))],
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            LinearProgressIndicator(value: (_index + 1) / _exercises.length),
            const SizedBox(height: AppSpacing.md),
            if (_resting)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(l10n.fitnessResting, style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: AppSpacing.md),
                      Text('$_secondsLeft', style: Theme.of(context).textTheme.displayLarge),
                      const SizedBox(height: AppSpacing.lg),
                      OutlinedButton(onPressed: _next, child: Text(l10n.fitnessSkipRest)),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: ListView(
                  children: [
                    Text(exercise?.name ?? current.exerciseId, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
                    const SizedBox(height: AppSpacing.sm),
                    if (exercise != null) ExerciseDemonstration(exercise: exercise),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpacing.sm,
                      children: [
                        if (current.sets != null) Chip(label: Text('${current.sets} ${l10n.fitnessSets}')),
                        if (current.reps != null) Chip(label: Text('${current.reps} ${l10n.fitnessReps}')),
                        if (current.durationSeconds != null) Chip(label: Text('${current.durationSeconds}s')),
                      ],
                    ),
                    if (exercise != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(exercise.instructions, textAlign: TextAlign.center),
                    ],
                  ],
                ),
              ),
            if (!_resting)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Row(
                  children: [
                    if (_index > 0)
                      Expanded(child: OutlinedButton(onPressed: _previous, child: Text(l10n.fitnessPreviousExercise))),
                    if (_index > 0) const SizedBox(width: AppSpacing.sm),
                    Expanded(child: TextButton(onPressed: _next, child: Text(l10n.fitnessSkipExercise))),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: _completeCurrent,
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppTouchTarget.minimum)),
                        child: Text(l10n.fitnessCompleteExercise),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
