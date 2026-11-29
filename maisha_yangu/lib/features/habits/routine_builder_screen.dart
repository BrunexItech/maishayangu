import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/habits_providers.dart';
import 'data/habits_repository.dart';
import 'domain/habit_icons.dart';
import 'domain/routine_step.dart';

const _kWeekDays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

/// §10/§11 Routine Builder — add existing habits or custom steps, reorder
/// with move-up/move-down controls (no drag-and-drop package in this
/// project, so this is the accessible, honest alternative — never fake
/// drag-and-drop), edit/remove steps, set schedule and save.
class RoutineBuilderScreen extends ConsumerStatefulWidget {
  const RoutineBuilderScreen({super.key, this.existingRoutineId});
  final String? existingRoutineId;

  @override
  ConsumerState<RoutineBuilderScreen> createState() => _RoutineBuilderScreenState();
}

class _RoutineBuilderScreenState extends ConsumerState<RoutineBuilderScreen> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final List<RoutineStep> _steps = [];
  Set<int> _scheduleDays = {};
  TimeOfDay? _startTime;
  bool _loaded = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingRoutineId != null) {
      _loadExisting();
    } else {
      _loaded = true;
    }
  }

  Future<void> _loadExisting() async {
    final routine = await ref.read(routinesRepositoryProvider).getRoutine(widget.existingRoutineId!);
    if (!mounted) return;
    setState(() {
      _nameController.text = routine.name;
      _descController.text = routine.description ?? '';
      _steps.addAll(routine.steps);
      _scheduleDays = routine.scheduleDays.toSet();
      if (routine.startTime != null) {
        final parts = routine.startTime!.split(':');
        _startTime = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
      }
      _loaded = true;
    });
  }

  Future<void> _addHabitStep() async {
    final habits = await ref.read(habitsRepositoryProvider).listHabits();
    if (!mounted) return;
    final selected = await showModalBottomSheet<Habit>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        builder: (context, scrollController) => habits.isEmpty
            ? Center(child: Text(AppLocalizations.of(context).habitsNoneYetLong))
            : ListView.builder(
                controller: scrollController,
                itemCount: habits.length,
                itemBuilder: (context, index) {
                  final h = habits[index];
                  return ListTile(leading: Icon(habitIconFor(h.icon)), title: Text(h.name), onTap: () => Navigator.of(context).pop(h));
                },
              ),
      ),
    );
    if (selected != null) setState(() => _steps.add(RoutineStep.habit(habitId: selected.id)));
  }

  Future<void> _addCustomStep() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.habitsAddCustomStep),
        content: TextField(controller: controller, decoration: InputDecoration(labelText: l10n.habitsStepTitle)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: Text(l10n.commonSave)),
        ],
      ),
    );
    if (title != null && title.isNotEmpty) setState(() => _steps.add(RoutineStep.custom(title: title)));
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_nameController.text.trim().isEmpty || _steps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.commonInvalidInput)));
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(routinesRepositoryProvider);
    final startTimeStr = _startTime != null ? '${_startTime!.hour.toString().padLeft(2, '0')}:${_startTime!.minute.toString().padLeft(2, '0')}' : null;
    try {
      if (widget.existingRoutineId != null) {
        await repo.updateRoutine(
          widget.existingRoutineId!,
          name: _nameController.text.trim(),
          description: _descController.text.trim(),
          scheduleDays: _scheduleDays.toList(),
          startTime: startTimeStr,
          steps: _steps,
        );
      } else {
        await repo.createRoutine(
          name: _nameController.text.trim(),
          description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
          scheduleDays: _scheduleDays.toList(),
          startTime: startTimeStr,
          steps: _steps,
        );
      }
      invalidateAllHabitsData(ref);
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_loaded) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existingRoutineId != null ? l10n.habitsEditRoutine : l10n.habitsCreateRoutine),
        actions: [TextButton(onPressed: _saving ? null : _save, child: Text(l10n.commonSave))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          TextField(controller: _nameController, decoration: InputDecoration(labelText: l10n.habitsRoutineName)),
          const SizedBox(height: AppSpacing.sm),
          TextField(controller: _descController, maxLines: 2, decoration: InputDecoration(labelText: l10n.habitsDescriptionOptional)),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.habitsRoutineDays, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              for (var i = 0; i < 7; i++)
                FilterChip(label: Text(_kWeekDays[i]), selected: _scheduleDays.contains(i), onSelected: (v) => setState(() => v ? _scheduleDays.add(i) : _scheduleDays.remove(i))),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.habitsRoutineStartTime),
            trailing: Text(_startTime?.format(context) ?? l10n.habitsTimeAnytime),
            onTap: () async {
              final picked = await showTimePicker(context: context, initialTime: _startTime ?? TimeOfDay.now());
              if (picked != null) setState(() => _startTime = picked);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.habitsRoutineSteps, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              Row(
                children: [
                  TextButton.icon(onPressed: _addHabitStep, icon: const Icon(Icons.add_task_outlined), label: Text(l10n.habitsAddHabitStep)),
                  TextButton.icon(onPressed: _addCustomStep, icon: const Icon(Icons.add), label: Text(l10n.habitsAddCustomStep)),
                ],
              ),
            ],
          ),
          if (_steps.isEmpty) Text(l10n.habitsNoStepsYet),
          for (var i = 0; i < _steps.length; i++)
            _StepTile(
              step: _steps[i],
              index: i,
              onMoveUp: i > 0 ? () => setState(() => _steps.insert(i - 1, _steps.removeAt(i))) : null,
              onMoveDown: i < _steps.length - 1 ? () => setState(() => _steps.insert(i + 1, _steps.removeAt(i))) : null,
              onRemove: () => setState(() => _steps.removeAt(i)),
            ),
        ],
      ),
    );
  }
}

class _StepTile extends ConsumerWidget {
  const _StepTile({required this.step, required this.index, required this.onMoveUp, required this.onMoveDown, required this.onRemove});
  final RoutineStep step;
  final int index;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (step.type == 'habit') {
      return FutureBuilder<Habit>(
        future: ref.read(habitsRepositoryProvider).getHabit(step.habitId!),
        builder: (context, snapshot) =>
            _row(context, snapshot.data?.name ?? '…', icon: snapshot.data != null ? habitIconFor(snapshot.data!.icon) : Icons.hourglass_empty),
      );
    }
    return _row(context, step.title ?? '', icon: Icons.notes);
  }

  Widget _row(BuildContext context, String label, {required IconData icon}) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(label),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(icon: const Icon(Icons.arrow_upward, size: 18), onPressed: onMoveUp),
            IconButton(icon: const Icon(Icons.arrow_downward, size: 18), onPressed: onMoveDown),
            IconButton(icon: const Icon(Icons.delete_outline, size: 18), onPressed: onRemove),
          ],
        ),
      ),
    );
  }
}
