import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/goals_providers.dart';
import 'data/goals_repository.dart';

/// §13 — Action Plan: create/edit/complete/reorder/remove action steps, with
/// a compact total/completed/remaining progress summary from real records.
class GoalActionPlanScreen extends ConsumerWidget {
  const GoalActionPlanScreen({super.key, required this.goalId});
  final String goalId;

  Future<void> _showStepDialog(BuildContext context, WidgetRef ref, {GoalActionStep? existing}) async {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController(text: existing?.title ?? '');
    String priority = existing?.priority ?? 'normal';

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? l10n.goalsNewActionStep : l10n.goalsEditActionStep),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleController, decoration: InputDecoration(labelText: l10n.goalsTitleField)),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  ChoiceChip(label: Text(l10n.goalsPriorityLow), selected: priority == 'low', onSelected: (_) => setDialogState(() => priority = 'low')),
                  ChoiceChip(label: Text(l10n.goalsPriorityMedium), selected: priority == 'normal', onSelected: (_) => setDialogState(() => priority = 'normal')),
                  ChoiceChip(label: Text(l10n.goalsPriorityHigh), selected: priority == 'high', onSelected: (_) => setDialogState(() => priority = 'high')),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(l10n.commonCancel)),
            FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(l10n.commonSave)),
          ],
        ),
      ),
    );

    if (result == true && titleController.text.trim().isNotEmpty) {
      final repo = ref.read(goalsRepositoryProvider);
      if (existing == null) {
        await repo.addActionStep(goalId, titleController.text.trim(), priority: priority);
      } else {
        await repo.updateActionStep(goalId, existing.id, title: titleController.text.trim(), priority: priority);
      }
      ref.invalidate(goalActionStepsProvider(goalId));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final stepsAsync = ref.watch(goalActionStepsProvider(goalId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsActionPlanTitle)),
      floatingActionButton: FloatingActionButton(onPressed: () => _showStepDialog(context, ref), child: const Icon(Icons.add)),
      body: stepsAsync.when(
        data: (steps) {
          if (steps.isEmpty) {
            return EmptyState(icon: Icons.checklist_outlined, message: l10n.goalsNoActionStepsYet, action: FilledButton(onPressed: () => _showStepDialog(context, ref), child: Text(l10n.goalsAddActionStep)));
          }
          final completed = steps.where((s) => s.completed).length;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _Stat(value: '${steps.length}', label: l10n.goalsStatTotal),
                        _Stat(value: '$completed', label: l10n.goalsStatCompleted),
                        _Stat(value: '${steps.length - completed}', label: l10n.goalsStatRemaining),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ReorderableListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  itemCount: steps.length,
                  onReorder: (oldIndex, newIndex) async {
                    if (newIndex > oldIndex) newIndex -= 1;
                    final reordered = [...steps];
                    final item = reordered.removeAt(oldIndex);
                    reordered.insert(newIndex, item);
                    final repo = ref.read(goalsRepositoryProvider);
                    for (var i = 0; i < reordered.length; i++) {
                      await repo.updateActionStep(goalId, reordered[i].id, position: i);
                    }
                    ref.invalidate(goalActionStepsProvider(goalId));
                  },
                  itemBuilder: (context, index) {
                    final step = steps[index];
                    return Card(
                      key: ValueKey(step.id),
                      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: CheckboxListTile(
                        value: step.completed,
                        activeColor: AppColors.primary,
                        title: Text(step.title, style: TextStyle(decoration: step.completed ? TextDecoration.lineThrough : null)),
                        subtitle: step.dueDate != null ? Text('${step.dueDate!.day}/${step.dueDate!.month}/${step.dueDate!.year}') : null,
                        secondary: PopupMenuButton<String>(
                          onSelected: (action) async {
                            final repo = ref.read(goalsRepositoryProvider);
                            if (action == 'edit') {
                              await _showStepDialog(context, ref, existing: step);
                            } else if (action == 'delete') {
                              await repo.deleteActionStep(goalId, step.id);
                              ref.invalidate(goalActionStepsProvider(goalId));
                            }
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
                            PopupMenuItem(value: 'delete', child: Text(l10n.commonDelete)),
                          ],
                        ),
                        onChanged: (checked) async {
                          await ref.read(goalsRepositoryProvider).updateActionStep(goalId, step.id, status: checked == true ? 'completed' : 'pending');
                          ref.invalidate(goalActionStepsProvider(goalId));
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(icon: Icons.cloud_off_outlined, message: l10n.goalsCouldNotLoad),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
