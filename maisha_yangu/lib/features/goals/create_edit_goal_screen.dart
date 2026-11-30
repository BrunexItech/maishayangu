import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/goals_providers.dart';
import 'data/goals_repository.dart';
import 'domain/goal_categories.dart';
import 'domain/goal_enums.dart';
import 'domain/goal_templates.dart';

/// §10 — Create/Edit Goal. Supports all five goal types (§10 E) without
/// forcing every goal to be numeric, and never saves an empty record.
class CreateEditGoalScreen extends ConsumerStatefulWidget {
  const CreateEditGoalScreen({super.key, this.existingGoal, this.template, this.initialCategoryId});

  final Goal? existingGoal;
  final GoalTemplate? template;
  final String? initialCategoryId;

  @override
  ConsumerState<CreateEditGoalScreen> createState() => _CreateEditGoalScreenState();
}

class _CreateEditGoalScreenState extends ConsumerState<CreateEditGoalScreen> {
  late final _titleController = TextEditingController(text: widget.existingGoal?.title ?? widget.template?.title ?? '');
  late final _descriptionController = TextEditingController(text: widget.existingGoal?.description ?? widget.template?.description ?? '');
  late final _reasonController = TextEditingController(text: widget.existingGoal?.reason ?? '');
  late final _unitController = TextEditingController(text: widget.existingGoal?.unit ?? widget.template?.unit ?? '');
  late final _startingValueController = TextEditingController(text: widget.existingGoal?.startingValue?.toString() ?? '');
  late final _targetValueController = TextEditingController(text: widget.existingGoal?.targetValue?.toString() ?? '');

  late String? _categoryId = widget.existingGoal?.category ?? widget.template?.categoryId ?? widget.initialCategoryId;
  late GoalType _goalType = widget.existingGoal != null
      ? GoalTypeJson.fromValue(widget.existingGoal!.progressMethod == 'numeric' ? 'numeric' : widget.existingGoal!.progressMethod == 'milestones' ? 'milestone' : widget.existingGoal!.progressMethod == 'completion' ? 'completion' : 'custom')
      : (widget.template?.goalType ?? GoalType.custom);
  late GoalDirection _direction = widget.existingGoal?.direction ?? GoalDirection.increase;
  late GoalPriority _priority = widget.existingGoal?.priority ?? GoalPriority.medium;
  DateTime? _targetDate;
  bool _isPrivate = true;
  bool _isSaving = false;
  String? _errorMessage;

  bool get _isEditing => widget.existingGoal != null;

  @override
  void initState() {
    super.initState();
    _targetDate = widget.existingGoal?.targetDate;
    _isPrivate = widget.existingGoal?.isPrivate ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _reasonController.dispose();
    _unitController.dispose();
    _startingValueController.dispose();
    _targetValueController.dispose();
    super.dispose();
  }

  Future<void> _pickTargetDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
    );
    if (picked != null) setState(() => _targetDate = picked);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_titleController.text.trim().isEmpty) {
      setState(() => _errorMessage = l10n.goalsTitleRequired);
      return;
    }

    double? startingValue;
    double? targetValue;
    if (_goalType == GoalType.numeric) {
      startingValue = double.tryParse(_startingValueController.text.trim());
      targetValue = double.tryParse(_targetValueController.text.trim());
      if (startingValue == null || targetValue == null) {
        setState(() => _errorMessage = l10n.goalsNumericValuesRequired);
        return;
      }
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(goalsRepositoryProvider);
      if (_isEditing) {
        await repo.updateGoal(
          widget.existingGoal!.id,
          title: _titleController.text.trim(),
          category: _categoryId,
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          reason: _reasonController.text.trim().isEmpty ? null : _reasonController.text.trim(),
          targetDate: _targetDate,
          priority: _priority,
          startingValue: startingValue,
          targetValue: targetValue,
          unit: _unitController.text.trim().isEmpty ? null : _unitController.text.trim(),
          direction: _direction,
          isPrivate: _isPrivate,
        );
        invalidateAllGoalsData(ref);
        ref.invalidate(goalProvider(widget.existingGoal!.id));
        if (!mounted) return;
        context.pop();
      } else {
        final goal = await repo.createGoal(
          title: _titleController.text.trim(),
          category: _categoryId,
          description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
          reason: _reasonController.text.trim().isEmpty ? null : _reasonController.text.trim(),
          goalType: _goalType,
          targetDate: _targetDate,
          priority: _priority,
          progressMethod: _goalType.defaultProgressMethod,
          startingValue: startingValue,
          targetValue: targetValue,
          currentValue: startingValue,
          unit: _unitController.text.trim().isEmpty ? null : _unitController.text.trim(),
          direction: _direction,
          isPrivate: _isPrivate,
        );
        if (_goalType == GoalType.milestone && widget.template != null) {
          for (final title in widget.template!.suggestedMilestones) {
            await repo.addMilestone(goal.id, title);
          }
        }
        invalidateAllGoalsData(ref);
        if (!mounted) return;
        context.go('/goals/${goal.id}');
      }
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
      appBar: AppBar(title: Text(_isEditing ? l10n.goalsEditGoal : l10n.goalsNewGoal)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(controller: _titleController, decoration: InputDecoration(labelText: l10n.goalsTitleField)),
            const SizedBox(height: AppSpacing.md),
            TextField(controller: _descriptionController, maxLines: 2, decoration: InputDecoration(labelText: l10n.goalsDescriptionField)),
            const SizedBox(height: AppSpacing.md),
            TextField(controller: _reasonController, maxLines: 2, decoration: InputDecoration(labelText: l10n.goalsReasonField, hintText: l10n.goalsReasonHint)),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.goalsCategoryLabel, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final c in goalCategories)
                  ChoiceChip(label: Text(c.label), selected: _categoryId == c.id, onSelected: (_) => setState(() => _categoryId = c.id)),
              ],
            ),
            if (!_isEditing) ...[
              const SizedBox(height: AppSpacing.md),
              Text(l10n.goalsTypeLabel, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  ChoiceChip(label: Text(l10n.goalsTypeNumeric), selected: _goalType == GoalType.numeric, onSelected: (_) => setState(() => _goalType = GoalType.numeric)),
                  ChoiceChip(label: Text(l10n.goalsTypeMilestone), selected: _goalType == GoalType.milestone, onSelected: (_) => setState(() => _goalType = GoalType.milestone)),
                  ChoiceChip(label: Text(l10n.goalsTypeHabitLinked), selected: _goalType == GoalType.habitLinked, onSelected: (_) => setState(() => _goalType = GoalType.habitLinked)),
                  ChoiceChip(label: Text(l10n.goalsTypeCompletion), selected: _goalType == GoalType.completion, onSelected: (_) => setState(() => _goalType = GoalType.completion)),
                  ChoiceChip(label: Text(l10n.goalsTypeCustom), selected: _goalType == GoalType.custom, onSelected: (_) => setState(() => _goalType = GoalType.custom)),
                ],
              ),
            ],
            if (_goalType == GoalType.numeric || (_isEditing && widget.existingGoal!.progressMethod == 'numeric')) ...[
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(child: TextField(controller: _startingValueController, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.goalsStartingValue))),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: TextField(controller: _targetValueController, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.goalsTargetValue))),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(controller: _unitController, decoration: InputDecoration(labelText: l10n.goalsUnitField, hintText: 'KES, books, kg...')),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<GoalDirection>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.goalsDirectionIncrease),
                      value: GoalDirection.increase,
                      groupValue: _direction,
                      onChanged: (v) => setState(() => _direction = v!),
                    ),
                  ),
                  Expanded(
                    child: RadioListTile<GoalDirection>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.goalsDirectionDecrease),
                      value: GoalDirection.decrease,
                      groupValue: _direction,
                      onChanged: (v) => setState(() => _direction = v!),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _pickTargetDate,
              icon: const Icon(Icons.event_outlined),
              label: Text(_targetDate == null ? l10n.goalsPickTargetDate : '${_targetDate!.day}/${_targetDate!.month}/${_targetDate!.year}'),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.goalsPriorityLabel, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                ChoiceChip(label: Text(l10n.goalsPriorityLow), selected: _priority == GoalPriority.low, onSelected: (_) => setState(() => _priority = GoalPriority.low)),
                ChoiceChip(label: Text(l10n.goalsPriorityMedium), selected: _priority == GoalPriority.medium, onSelected: (_) => setState(() => _priority = GoalPriority.medium)),
                ChoiceChip(label: Text(l10n.goalsPriorityHigh), selected: _priority == GoalPriority.high, onSelected: (_) => setState(() => _priority = GoalPriority.high)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.goalsPrivateLabel),
              value: _isPrivate,
              onChanged: (v) => setState(() => _isPrivate = v),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(_isEditing ? l10n.commonSaveChanges : l10n.goalsCreateGoalButton),
            ),
          ],
        ),
      ),
    );
  }
}
