import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/fitness_providers.dart';
import 'domain/exercise_catalog.dart';

/// Workout Plan Builder (§9): select exercises, arrange them, set
/// reps/duration/sets/rest, save. Editing an existing plan is the same
/// screen, loaded with [existingPlanId].
class WorkoutPlanBuilderScreen extends ConsumerStatefulWidget {
  const WorkoutPlanBuilderScreen({super.key, this.existingPlanId});
  final String? existingPlanId;

  @override
  ConsumerState<WorkoutPlanBuilderScreen> createState() => _WorkoutPlanBuilderScreenState();
}

class _WorkoutPlanBuilderScreenState extends ConsumerState<WorkoutPlanBuilderScreen> {
  final _nameController = TextEditingController();
  final List<_PlanExerciseDraft> _exercises = [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingPlanId != null) {
      _loadExisting();
    } else {
      _nameController.text = 'My Workout';
      _loaded = true;
    }
  }

  Future<void> _loadExisting() async {
    final repo = ref.read(fitnessRepositoryProvider);
    final plan = await repo.getPlan(widget.existingPlanId!);
    final planExercises = await repo.listPlanExercises(widget.existingPlanId!);
    if (!mounted) return;
    setState(() {
      _nameController.text = plan.name;
      _exercises.addAll(planExercises.map((e) => _PlanExerciseDraft(exerciseId: e.exerciseId, sets: e.sets, reps: e.reps, durationSeconds: e.durationSeconds, restSeconds: e.restSeconds)));
      _loaded = true;
    });
  }

  void _addExercise(Exercise exercise) {
    setState(() => _exercises.add(_PlanExerciseDraft(
          exerciseId: exercise.id,
          sets: exercise.defaultReps != null ? 3 : null,
          reps: exercise.defaultReps,
          durationSeconds: exercise.defaultDurationSeconds,
          restSeconds: exercise.defaultRestSeconds,
        )));
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_nameController.text.trim().isEmpty || _exercises.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.commonInvalidInput)));
      return;
    }
    final repo = ref.read(fitnessRepositoryProvider);
    String planId;
    if (widget.existingPlanId != null) {
      planId = widget.existingPlanId!;
      await repo.updatePlan(planId, name: _nameController.text.trim());
      final existing = await repo.listPlanExercises(planId);
      for (final e in existing) {
        await repo.removePlanExercise(e.id);
      }
    } else {
      planId = await repo.createPlan(name: _nameController.text.trim());
    }
    for (var i = 0; i < _exercises.length; i++) {
      final draft = _exercises[i];
      await repo.addExerciseToPlan(planId, exerciseId: draft.exerciseId, sets: draft.sets, reps: draft.reps, durationSeconds: draft.durationSeconds, restSeconds: draft.restSeconds, orderIndex: i);
    }
    invalidateAllFitnessData(ref);
    if (mounted) context.pop();
  }

  Future<void> _pickExercise() async {
    final selected = await showModalBottomSheet<Exercise>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        builder: (context, scrollController) => ListView.builder(
          controller: scrollController,
          itemCount: exerciseCatalog.length,
          itemBuilder: (context, index) {
            final e = exerciseCatalog[index];
            return ListTile(title: Text(e.name), subtitle: Text(e.difficulty), onTap: () => Navigator.of(context).pop(e));
          },
        ),
      ),
    );
    if (selected != null) _addExercise(selected);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_loaded) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingPlanId != null ? l10n.fitnessEditWorkout : l10n.fitnessCreateWorkout),
        actions: [TextButton(onPressed: _save, child: Text(l10n.commonSave))],
      ),
      floatingActionButton: FloatingActionButton(onPressed: _pickExercise, child: const Icon(Icons.add)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          TextField(controller: _nameController, decoration: InputDecoration(labelText: l10n.fitnessWorkoutName)),
          const SizedBox(height: AppSpacing.md),
          if (_exercises.isEmpty) Text(l10n.fitnessAddExercisesPrompt, style: Theme.of(context).textTheme.bodyMedium),
          for (var i = 0; i < _exercises.length; i++) _ExerciseDraftTile(
                draft: _exercises[i],
                index: i,
                total: _exercises.length,
                onMoveUp: i > 0 ? () => setState(() => _exercises.insert(i - 1, _exercises.removeAt(i))) : null,
                onMoveDown: i < _exercises.length - 1 ? () => setState(() => _exercises.insert(i + 1, _exercises.removeAt(i))) : null,
                onRemove: () => setState(() => _exercises.removeAt(i)),
                onChanged: (updated) => setState(() => _exercises[i] = updated),
              ),
        ],
      ),
    );
  }
}

class _PlanExerciseDraft {
  _PlanExerciseDraft({required this.exerciseId, this.sets, this.reps, this.durationSeconds, this.restSeconds});
  final String exerciseId;
  int? sets;
  int? reps;
  int? durationSeconds;
  int? restSeconds;
}

class _ExerciseDraftTile extends StatelessWidget {
  const _ExerciseDraftTile({
    required this.draft,
    required this.index,
    required this.total,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRemove,
    required this.onChanged,
  });
  final _PlanExerciseDraft draft;
  final int index;
  final int total;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback onRemove;
  final ValueChanged<_PlanExerciseDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final exercise = findExercise(draft.exerciseId);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(exercise?.name ?? draft.exerciseId, style: Theme.of(context).textTheme.titleMedium)),
                IconButton(icon: const Icon(Icons.arrow_upward, size: 18), onPressed: onMoveUp),
                IconButton(icon: const Icon(Icons.arrow_downward, size: 18), onPressed: onMoveDown),
                IconButton(icon: const Icon(Icons.delete_outline, size: 18), onPressed: onRemove),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    initialValue: draft.sets?.toString() ?? '',
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: l10n.fitnessSets),
                    onChanged: (v) => onChanged(draft..sets = int.tryParse(v)),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: TextFormField(
                    initialValue: draft.reps?.toString() ?? '',
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: l10n.fitnessReps),
                    onChanged: (v) => onChanged(draft..reps = int.tryParse(v)),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: TextFormField(
                    initialValue: draft.restSeconds?.toString() ?? '',
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: l10n.fitnessRestSeconds),
                    onChanged: (v) => onChanged(draft..restSeconds = int.tryParse(v)),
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
