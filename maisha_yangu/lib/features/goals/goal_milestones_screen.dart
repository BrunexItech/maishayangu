import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/goals_providers.dart';
import 'data/goals_repository.dart';

/// §12 — Milestones: list, status, create/edit, completion, and a simple
/// purple/teal roadmap visualization (never a static graphic).
class GoalMilestonesScreen extends ConsumerWidget {
  const GoalMilestonesScreen({super.key, required this.goalId});
  final String goalId;

  Future<void> _showMilestoneDialog(BuildContext context, WidgetRef ref, {GoalMilestone? existing}) async {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController(text: existing?.title ?? '');
    final descController = TextEditingController(text: existing?.description ?? '');
    DateTime? dueDate = existing?.dueDate;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? l10n.goalsNewMilestone : l10n.goalsEditMilestone),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleController, decoration: InputDecoration(labelText: l10n.goalsTitleField)),
              const SizedBox(height: AppSpacing.sm),
              TextField(controller: descController, decoration: InputDecoration(labelText: l10n.goalsDescriptionField)),
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showDatePicker(context: dialogContext, initialDate: dueDate ?? DateTime.now(), firstDate: DateTime.now().subtract(const Duration(days: 3650)), lastDate: DateTime.now().add(const Duration(days: 3650)));
                  if (picked != null) setDialogState(() => dueDate = picked);
                },
                icon: const Icon(Icons.event_outlined),
                label: Text(dueDate == null ? l10n.goalsPickTargetDate : '${dueDate!.day}/${dueDate!.month}/${dueDate!.year}'),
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
        await repo.addMilestone(goalId, titleController.text.trim(), description: descController.text.trim().isEmpty ? null : descController.text.trim(), dueDate: dueDate);
      } else {
        await repo.updateMilestone(goalId, existing.id, title: titleController.text.trim(), description: descController.text.trim(), dueDate: dueDate);
      }
      ref.invalidate(goalMilestonesProvider(goalId));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final milestonesAsync = ref.watch(goalMilestonesProvider(goalId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsMilestonesTitle)),
      floatingActionButton: FloatingActionButton(onPressed: () => _showMilestoneDialog(context, ref), child: const Icon(Icons.add)),
      body: milestonesAsync.when(
        data: (milestones) {
          if (milestones.isEmpty) {
            return EmptyState(icon: Icons.flag_circle_outlined, message: l10n.goalsNoMilestonesYet, action: FilledButton(onPressed: () => _showMilestoneDialog(context, ref), child: Text(l10n.goalsAddMilestone)));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: milestones.length,
            itemBuilder: (context, index) {
              final m = milestones[index];
              final color = m.completed ? AppColors.secondary : (m.status == 'in_progress' ? AppColors.primary : AppColors.borderFor(context));
              return Card(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: color, child: Icon(m.completed ? Icons.check : Icons.flag_outlined, color: Colors.white, size: 18)),
                  title: Text(m.title, style: TextStyle(decoration: m.completed ? TextDecoration.lineThrough : null)),
                  subtitle: m.dueDate != null ? Text('${m.dueDate!.day}/${m.dueDate!.month}/${m.dueDate!.year}') : null,
                  onTap: () => _showMilestoneDialog(context, ref, existing: m),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) async {
                      final repo = ref.read(goalsRepositoryProvider);
                      if (action == 'complete') {
                        await repo.completeMilestone(goalId, m.id);
                      } else if (action == 'reopen') {
                        await repo.updateMilestone(goalId, m.id, status: 'upcoming');
                      } else if (action == 'delete') {
                        await repo.deleteMilestone(goalId, m.id);
                      }
                      ref.invalidate(goalMilestonesProvider(goalId));
                    },
                    itemBuilder: (context) => [
                      if (!m.completed) PopupMenuItem(value: 'complete', child: Text(l10n.goalsMarkComplete)),
                      if (m.completed) PopupMenuItem(value: 'reopen', child: Text(l10n.goalsReopen)),
                      PopupMenuItem(value: 'delete', child: Text(l10n.commonDelete)),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(icon: Icons.cloud_off_outlined, message: l10n.goalsCouldNotLoad),
      ),
    );
  }
}
