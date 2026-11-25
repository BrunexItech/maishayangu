import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/goals_providers.dart';
import 'data/goals_repository.dart';

/// §11.2 goals, milestone-based progress — always labelled with the
/// calculation method in use, per the spec's acceptance criterion.
class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  Future<void> _showAddGoalDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.goalsNewGoal),
        content: TextField(controller: controller, decoration: InputDecoration(labelText: l10n.goalsTitleField)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: Text(l10n.commonAdd)),
        ],
      ),
    );
    if (title != null && title.isNotEmpty) {
      await ref.read(goalsRepositoryProvider).createMilestoneGoal(title);
      ref.invalidate(goalsListProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final goalsAsync = ref.watch(goalsListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsTitle)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddGoalDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: goalsAsync.when(
        data: (goals) {
          if (goals.isEmpty) {
            return EmptyState(icon: Icons.flag_outlined, message: l10n.goalsNoneYet);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: goals.length,
            itemBuilder: (context, index) => _GoalCard(goal: goals[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.goalsCouldNotLoad)),
      ),
    );
  }
}

class _GoalCard extends ConsumerStatefulWidget {
  const _GoalCard({required this.goal});
  final Goal goal;

  @override
  ConsumerState<_GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends ConsumerState<_GoalCard> {
  List<GoalMilestone> _milestones = [];
  GoalProgress? _progress;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final repo = ref.read(goalsRepositoryProvider);
    final milestones = await repo.listMilestones(widget.goal.id);
    final progress = await repo.getProgress(widget.goal.id);
    if (mounted) {
      setState(() {
        _milestones = milestones;
        _progress = progress;
      });
    }
  }

  Future<void> _addMilestone() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.goalsNewMilestone),
        content: TextField(controller: controller, decoration: InputDecoration(labelText: l10n.goalsTitleField)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: Text(l10n.commonAdd)),
        ],
      ),
    );
    if (title != null && title.isNotEmpty) {
      await ref.read(goalsRepositoryProvider).addMilestone(widget.goal.id, title);
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.goal.title, style: Theme.of(context).textTheme.titleMedium),
            if (_progress != null) ...[
              const SizedBox(height: AppSpacing.sm),
              LinearProgressIndicator(value: _progress!.fraction),
              Text(
                l10n.goalsProgressVia((_progress!.fraction * 100).round().toString(), _progress!.method),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            ..._milestones.map((m) => CheckboxListTile(
                  title: Text(m.title),
                  value: m.completed,
                  onChanged: m.completed
                      ? null
                      : (_) async {
                          await ref.read(goalsRepositoryProvider).completeMilestone(widget.goal.id, m.id);
                          await _refresh();
                        },
                )),
            TextButton.icon(onPressed: _addMilestone, icon: const Icon(Icons.add), label: Text(l10n.goalsAddMilestone)),
          ],
        ),
      ),
    );
  }
}
