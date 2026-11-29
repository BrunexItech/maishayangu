import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import '../../core/database/app_database.dart';
import 'data/health_providers.dart';

/// My Health Action Plan (§7). Actions can come from a risk assessment's
/// recommendations (§6, via RiskResultsScreen) or be added directly here.
/// Progress is derived from completion rows, never a mutable counter (see
/// HealthLocalRepository's doc comment) — §7's "completion tracking" and
/// "progress" without a competing task-management system.
class HealthActionPlanScreen extends ConsumerWidget {
  const HealthActionPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final actionsAsync = ref.watch(healthActionsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthActionPlanTitle)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddActionSheet(context, ref, l10n),
        child: const Icon(Icons.add),
      ),
      body: actionsAsync.when(
        data: (actions) {
          if (actions.isEmpty) {
            return EmptyState(
              icon: Icons.checklist_outlined,
              message: l10n.healthActionPlanEmpty,
              action: FilledButton(onPressed: () => _showAddActionSheet(context, ref, l10n), child: Text(l10n.healthActionPlanAdd)),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: actions.length,
            itemBuilder: (context, index) => _ActionTile(action: actions[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.commonCouldNotLoad,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(healthActionsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }

  void _showAddActionSheet(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final targetController = TextEditingController();
    var frequency = 'weekly';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.healthActionPlanAdd, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              TextField(controller: titleController, decoration: InputDecoration(labelText: l10n.healthActionPlanTitleLabel)),
              const SizedBox(height: AppSpacing.sm),
              TextField(controller: descController, decoration: InputDecoration(labelText: l10n.healthActionPlanDescriptionLabel), maxLines: 2),
              const SizedBox(height: AppSpacing.sm),
              TextField(controller: targetController, decoration: InputDecoration(labelText: l10n.healthActionPlanTargetLabel)),
              const SizedBox(height: AppSpacing.sm),
              Text(l10n.healthActionPlanFrequencyLabel, style: Theme.of(context).textTheme.labelLarge),
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  ChoiceChip(label: Text(l10n.healthActionPlanFrequencyDaily), selected: frequency == 'daily', onSelected: (_) => setState(() => frequency = 'daily')),
                  ChoiceChip(label: Text(l10n.healthActionPlanFrequencyWeekly), selected: frequency == 'weekly', onSelected: (_) => setState(() => frequency = 'weekly')),
                  ChoiceChip(label: Text(l10n.healthActionPlanFrequencyMonthly), selected: frequency == 'monthly', onSelected: (_) => setState(() => frequency = 'monthly')),
                  ChoiceChip(label: Text(l10n.healthActionPlanFrequencyOnce), selected: frequency == 'once', onSelected: (_) => setState(() => frequency = 'once')),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () async {
                  if (titleController.text.trim().isEmpty) return;
                  await ref.read(healthLocalRepositoryProvider).createAction(
                        actionType: 'custom',
                        title: titleController.text.trim(),
                        description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                        frequency: frequency,
                        target: targetController.text.trim().isEmpty ? null : targetController.text.trim(),
                      );
                  invalidateAllHealthData(ref);
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: Text(l10n.commonSave),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionTile extends ConsumerStatefulWidget {
  const _ActionTile({required this.action});
  final HealthAction action;

  @override
  ConsumerState<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends ConsumerState<_ActionTile> {
  int _refreshToken = 0;
  HealthAction get action => widget.action;

  String _frequencyLabel(AppLocalizations l10n) => switch (action.frequency) {
        'daily' => l10n.healthActionPlanFrequencyDaily,
        'weekly' => l10n.healthActionPlanFrequencyWeekly,
        'monthly' => l10n.healthActionPlanFrequencyMonthly,
        _ => l10n.healthActionPlanFrequencyOnce,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(action.title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  tooltip: l10n.healthActionPlanDelete,
                  onPressed: () async {
                    await ref.read(healthLocalRepositoryProvider).deleteAction(action.id);
                    invalidateAllHealthData(ref);
                  },
                ),
              ],
            ),
            if (action.description != null && action.description!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(action.description!, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Chip(label: Text(_frequencyLabel(l10n)), visualDensity: VisualDensity.compact),
                if (action.target != null && action.target!.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Chip(label: Text(action.target!), visualDensity: VisualDensity.compact),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            FutureBuilder<int>(
              key: ValueKey(_refreshToken),
              future: ref.read(healthLocalRepositoryProvider).completionsInCurrentPeriod(action.id, action.frequency),
              builder: (context, snapshot) {
                final done = (snapshot.data ?? 0) > 0;
                return Row(
                  children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: done ? 1.0 : 0.0,
                        backgroundColor: AppColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: done
                          ? null
                          : () async {
                              await ref.read(healthLocalRepositoryProvider).markActionCompleted(action.id);
                              setState(() => _refreshToken++);
                            },
                      child: Text(done ? l10n.healthActionPlanDoneForPeriod : l10n.healthActionPlanMarkDone),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
