import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/habits_providers.dart';
import 'data/habits_repository.dart';
import 'domain/routine_step.dart';

/// §11 Routine Execution — a focused, step-by-step screen: current step,
/// progress, next/previous, complete-step (which logs the linked habit if
/// the step references one), pause/resume/exit. §11 "do not artificially
/// award streaks" — completion only ever records what actually happened.
class RoutineExecutionScreen extends ConsumerStatefulWidget {
  const RoutineExecutionScreen({super.key, required this.routineId, required this.executionId});
  final String routineId;
  final String executionId;

  @override
  ConsumerState<RoutineExecutionScreen> createState() => _RoutineExecutionScreenState();
}

class _RoutineExecutionScreenState extends ConsumerState<RoutineExecutionScreen> {
  List<RoutineStep> _steps = [];
  int _index = 0;
  bool _loaded = false;
  bool _exiting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final routine = await ref.read(routinesRepositoryProvider).getRoutine(widget.routineId);
    final execution = await (ref.read(habitsLocalRepositoryProvider).getActiveExecution(widget.routineId));
    if (!mounted) return;
    setState(() {
      _steps = routine.steps;
      _index = execution?.currentStepIndex ?? 0;
      _loaded = true;
    });
  }

  Future<void> _completeStep() async {
    final step = _steps[_index];
    if (step.type == 'habit' && step.habitId != null) {
      await ref.read(habitsRepositoryProvider).logHabit(step.habitId!, occurredOn: DateTime.now(), done: true);
    }
    if (_index >= _steps.length - 1) {
      await _finish(status: 'completed');
      return;
    }
    final nextIndex = _index + 1;
    await ref.read(habitsLocalRepositoryProvider).updateExecutionStep(widget.executionId, nextIndex);
    if (!mounted) return;
    setState(() => _index = nextIndex);
  }

  Future<void> _previousStep() async {
    if (_index == 0) return;
    final prevIndex = _index - 1;
    await ref.read(habitsLocalRepositoryProvider).updateExecutionStep(widget.executionId, prevIndex);
    setState(() => _index = prevIndex);
  }

  Future<void> _finish({required String status}) async {
    await ref.read(habitsLocalRepositoryProvider).finishExecution(widget.executionId, status: status);
    if (mounted) context.go('/habits/routines');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_loaded) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_steps.isEmpty) {
      return Scaffold(body: Center(child: Text(l10n.habitsNoStepsYet)));
    }
    final step = _steps[_index];
    return Scaffold(
      appBar: AppBar(
        title: Text('${_index + 1}/${_steps.length}'),
        actions: [
          TextButton(
            onPressed: () async {
              if (_exiting) return;
              setState(() => _exiting = true);
              await _finish(status: 'abandoned');
            },
            child: Text(l10n.habitsExit),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            LinearProgressIndicator(value: (_index + 1) / _steps.length, backgroundColor: AppColors.border, color: AppColors.primary),
            const SizedBox(height: AppSpacing.xl),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: AppColors.softLavender,
                      child: Icon(step.type == 'habit' ? Icons.check_circle_outline : Icons.notes, size: 40, color: AppColors.primary),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (step.type == 'habit')
                      FutureBuilder<Habit>(
                        future: ref.read(habitsRepositoryProvider).getHabit(step.habitId!),
                        builder: (context, snapshot) => Text(snapshot.data?.name ?? '…', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
                      )
                    else
                      Text(step.title ?? '', style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
                    if (step.durationMinutes != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(l10n.habitsStepDurationMinutes(step.durationMinutes!), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                    ],
                  ],
                ),
              ),
            ),
            Row(
              children: [
                if (_index > 0) Expanded(child: OutlinedButton(onPressed: _previousStep, child: Text(l10n.habitsPreviousStep))),
                if (_index > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _completeStep,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppTouchTarget.minimum)),
                    child: Text(_index >= _steps.length - 1 ? l10n.habitsFinishRoutine : l10n.habitsCompleteStep),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
