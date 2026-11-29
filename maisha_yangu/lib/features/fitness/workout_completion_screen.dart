import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../core/database/app_database.dart';
import 'data/fitness_providers.dart';
import 'domain/exercise_catalog.dart';

/// Workout Completion (§11): a meaningful summary of what was actually
/// recorded (duration, exercises completed) — never a generic "great job"
/// screen with no real data behind it.
class WorkoutCompletionScreen extends ConsumerWidget {
  const WorkoutCompletionScreen({super.key, required this.sessionId});
  final String sessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final repo = ref.watch(fitnessRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.fitnessWorkoutCompleteTitle)),
      body: FutureBuilder<_CompletionData>(
        future: _load(repo),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final data = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Center(
                child: Icon(
                  data.session.status == 'completed' ? Icons.check_circle_outline : Icons.pause_circle_outline,
                  size: 72,
                  color: data.session.status == 'completed' ? AppColors.secondary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                data.session.status == 'completed' ? l10n.fitnessWorkoutCompleted : l10n.fitnessWorkoutEndedEarly,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _Stat(label: l10n.fitnessDuration, value: '${(data.session.durationSeconds ?? 0) ~/ 60} min'),
                  _Stat(label: l10n.fitnessExercisesCompleted, value: '${data.completedExercises}'),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              for (final ex in data.sessionExercises)
                ListTile(
                  leading: Icon(ex.completed ? Icons.check_circle : Icons.circle_outlined, color: ex.completed ? AppColors.secondary : AppColors.textSecondary),
                  title: Text(findExercise(ex.exerciseId)?.name ?? ex.exerciseId),
                ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(onPressed: () => context.go('/fitness'), child: Text(l10n.commonClose)),
            ],
          );
        },
      ),
    );
  }

  Future<_CompletionData> _load(dynamic repo) async {
    final session = await repo.getSession(sessionId) as WorkoutSession;
    final exercises = await repo.listSessionExercises(sessionId) as List<WorkoutSessionExercise>;
    return _CompletionData(session: session, sessionExercises: exercises, completedExercises: exercises.where((e) => e.completed).length);
  }
}

class _CompletionData {
  _CompletionData({required this.session, required this.sessionExercises, required this.completedExercises});
  final WorkoutSession session;
  final List<WorkoutSessionExercise> sessionExercises;
  final int completedExercises;
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
