import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/planner_providers.dart';
import 'data/planner_repository.dart';
import 'domain/planner_enums.dart';

/// §7/§8 — Task creation/editing in clear sections (not one giant form),
/// plus an inline checklist for existing tasks (§8: subtasks).
class CreateEditTaskScreen extends ConsumerStatefulWidget {
  const CreateEditTaskScreen({super.key, this.existingTask});
  final PlannerTask? existingTask;

  @override
  ConsumerState<CreateEditTaskScreen> createState() => _CreateEditTaskScreenState();
}

class _CreateEditTaskScreenState extends ConsumerState<CreateEditTaskScreen> {
  late final _titleController = TextEditingController(text: widget.existingTask?.title ?? '');
  late final _descriptionController = TextEditingController(text: widget.existingTask?.description ?? '');
  late final _notesController = TextEditingController(text: widget.existingTask?.notes ?? '');
  late final _checklistController = TextEditingController();

  late String? _category = widget.existingTask?.category;
  late TaskPriority _priority = widget.existingTask?.priority ?? TaskPriority.normal;
  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  int? _estimatedMinutes;
  PlannerRecurrence? _recurrence;
  bool _showRecurrence = false;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final due = widget.existingTask?.dueAt;
    if (due != null) {
      _dueDate = DateTime(due.year, due.month, due.day);
      _dueTime = TimeOfDay(hour: due.hour, minute: due.minute);
    }
    _estimatedMinutes = widget.existingTask?.estimatedDurationMinutes;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    _checklistController.dispose();
    super.dispose();
  }

  DateTime? get _combinedDueAt {
    if (_dueDate == null) return null;
    final t = _dueTime ?? const TimeOfDay(hour: 9, minute: 0);
    return DateTime(_dueDate!.year, _dueDate!.month, _dueDate!.day, t.hour, t.minute);
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(context: context, initialDate: _dueDate ?? DateTime.now(), firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 3650)));
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _pickDueTime() async {
    final picked = await showTimePicker(context: context, initialTime: _dueTime ?? TimeOfDay.now());
    if (picked != null) setState(() => _dueTime = picked);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_titleController.text.trim().isEmpty) {
      setState(() => _errorMessage = l10n.plannerTitleRequired);
      return;
    }
    if (_recurrence != null && _dueDate == null) {
      setState(() => _errorMessage = l10n.plannerRecurrenceNeedsDate);
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(plannerRepositoryProvider);
      if (_isEditing) {
        await repo.updateTask(
          widget.existingTask!.id,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          priority: _priority,
          category: _category,
          dueAt: _combinedDueAt,
          estimatedDurationMinutes: _estimatedMinutes,
          notes: _notesController.text.trim(),
        );
      } else {
        await repo.createTask(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          priority: _priority,
          category: _category,
          dueAt: _combinedDueAt,
          estimatedDurationMinutes: _estimatedMinutes,
          notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
          recurrence: _recurrence,
        );
      }
      invalidateAllPlannerData(ref);
      if (!mounted) return;
      context.pop();
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? l10n.plannerEditTask : l10n.plannerNewTask),
        actions: [
          if (_isEditing && widget.existingTask!.dueAt != null)
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () => context.push(
                '/planner/tasks/${widget.existingTask!.id}/reminders',
                extra: {'title': widget.existingTask!.title, 'at': widget.existingTask!.dueAt},
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(controller: _titleController, style: Theme.of(context).textTheme.titleMedium, decoration: InputDecoration(labelText: l10n.plannerTitleField)),
            const SizedBox(height: AppSpacing.md),
            TextField(controller: _descriptionController, maxLines: 2, decoration: InputDecoration(labelText: l10n.goalsDescriptionField)),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.plannerCategoryLabel, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [for (final c in plannerTaskCategories) ChoiceChip(label: Text(c), selected: _category == c, onSelected: (_) => setState(() => _category = c))],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.plannerPriorityLabel, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                ChoiceChip(label: Text(l10n.goalsPriorityLow), selected: _priority == TaskPriority.low, onSelected: (_) => setState(() => _priority = TaskPriority.low)),
                ChoiceChip(label: Text(l10n.plannerPriorityNormal), selected: _priority == TaskPriority.normal, onSelected: (_) => setState(() => _priority = TaskPriority.normal)),
                ChoiceChip(label: Text(l10n.goalsPriorityHigh), selected: _priority == TaskPriority.high, onSelected: (_) => setState(() => _priority = TaskPriority.high)),
                ChoiceChip(label: Text(l10n.plannerPriorityUrgent), selected: _priority == TaskPriority.urgent, onSelected: (_) => setState(() => _priority = TaskPriority.urgent)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDueDate,
                    icon: const Icon(Icons.event_outlined),
                    label: Text(_dueDate == null ? l10n.plannerPickDueDate : '${_dueDate!.day}/${_dueDate!.month}/${_dueDate!.year}', overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _dueDate == null ? null : _pickDueTime,
                    icon: const Icon(Icons.access_time),
                    label: Text(_dueTime == null ? l10n.plannerPickTime : _dueTime!.format(context), overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.plannerEstimatedDuration),
              onChanged: (v) => _estimatedMinutes = int.tryParse(v),
              controller: TextEditingController(text: _estimatedMinutes?.toString() ?? ''),
            ),
            if (!_isEditing) ...[
              const SizedBox(height: AppSpacing.md),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.plannerRepeatLabel),
                value: _showRecurrence,
                onChanged: (v) => setState(() {
                  _showRecurrence = v;
                  if (!v) _recurrence = null;
                }),
              ),
              if (_showRecurrence) _RecurrencePicker(value: _recurrence, onChanged: (r) => setState(() => _recurrence = r)),
            ],
            const SizedBox(height: AppSpacing.md),
            TextField(controller: _notesController, maxLines: 3, decoration: InputDecoration(labelText: l10n.goalsReflectionText)),
            if (_isEditing) ...[
              const SizedBox(height: AppSpacing.lg),
              _ChecklistSection(taskId: widget.existingTask!.id),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(_isEditing ? l10n.commonSaveChanges : l10n.plannerCreateTaskButton),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecurrencePicker extends StatefulWidget {
  const _RecurrencePicker({required this.value, required this.onChanged});
  final PlannerRecurrence? value;
  final ValueChanged<PlannerRecurrence?> onChanged;

  @override
  State<_RecurrencePicker> createState() => _RecurrencePickerState();
}

class _RecurrencePickerState extends State<_RecurrencePicker> {
  String _type = 'daily';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          children: [
            ChoiceChip(label: Text(l10n.plannerRecurrenceDaily), selected: _type == 'daily', onSelected: (_) => setState(() { _type = 'daily'; widget.onChanged(const PlannerRecurrenceDaily()); })),
            ChoiceChip(label: Text(l10n.plannerRecurrenceWeekly), selected: _type == 'weekly', onSelected: (_) => setState(() { _type = 'weekly'; widget.onChanged(const PlannerRecurrenceWeekly([1])); })),
            ChoiceChip(label: Text(l10n.plannerRecurrenceMonthly), selected: _type == 'monthly', onSelected: (_) => setState(() { _type = 'monthly'; widget.onChanged(const PlannerRecurrenceMonthly(1)); })),
          ],
        ),
      ],
    );
  }
}

class _ChecklistSection extends ConsumerStatefulWidget {
  const _ChecklistSection({required this.taskId});
  final String taskId;

  @override
  ConsumerState<_ChecklistSection> createState() => _ChecklistSectionState();
}

class _ChecklistSectionState extends ConsumerState<_ChecklistSection> {
  final _controller = TextEditingController();

  Future<void> _add() async {
    if (_controller.text.trim().isEmpty) return;
    await ref.read(plannerRepositoryProvider).addChecklistItem(widget.taskId, _controller.text.trim());
    _controller.clear();
    ref.invalidate(checklistItemsProvider(widget.taskId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final itemsAsync = ref.watch(checklistItemsProvider(widget.taskId));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.plannerChecklistLabel, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: AppSpacing.xs),
        itemsAsync.when(
          data: (items) => Column(
            children: [
              for (final item in items)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: item.completed,
                  activeColor: AppColors.primary,
                  title: Text(item.title, style: TextStyle(decoration: item.completed ? TextDecoration.lineThrough : null)),
                  onChanged: (checked) async {
                    await ref.read(plannerRepositoryProvider).updateChecklistItem(widget.taskId, item.id, completed: checked);
                    ref.invalidate(checklistItemsProvider(widget.taskId));
                  },
                  secondary: IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () async {
                      await ref.read(plannerRepositoryProvider).deleteChecklistItem(widget.taskId, item.id);
                      ref.invalidate(checklistItemsProvider(widget.taskId));
                    },
                  ),
                ),
            ],
          ),
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
        ),
        Row(
          children: [
            Expanded(child: TextField(controller: _controller, decoration: InputDecoration(hintText: l10n.plannerAddChecklistItem), onSubmitted: (_) => _add())),
            IconButton(icon: const Icon(Icons.add), onPressed: _add),
          ],
        ),
      ],
    );
  }
}
