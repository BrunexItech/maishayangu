import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/tasks_providers.dart';

/// §11.3: Ratiba. Tasks work without any other module enabled.
class PlannerScreen extends ConsumerWidget {
  const PlannerScreen({super.key});

  Future<void> _addTask(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.plannerNewTask),
        content: TextField(controller: controller, decoration: InputDecoration(labelText: l10n.plannerTitleField)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: Text(l10n.commonAdd)),
        ],
      ),
    );
    if (title != null && title.isNotEmpty) {
      await ref.read(tasksRepositoryProvider).createTask(title: title);
      ref.invalidate(tasksListProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tasksAsync = ref.watch(tasksListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.plannerTitle)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addTask(context, ref),
        child: const Icon(Icons.add),
      ),
      body: tasksAsync.when(
        data: (tasks) {
          final open = tasks.where((t) => t.status == 'open').toList();
          final completed = tasks.where((t) => t.status == 'completed').toList();
          if (tasks.isEmpty) {
            return EmptyState(icon: Icons.task_alt_outlined, message: l10n.plannerNoneYet);
          }
          final colorScheme = Theme.of(context).colorScheme;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              ...open.map((task) => Card(
                    child: CheckboxListTile(
                      secondary: Icon(Icons.radio_button_unchecked, color: colorScheme.primary),
                      title: Text(task.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      value: false,
                      activeColor: colorScheme.primary,
                      onChanged: (_) async {
                        await ref.read(tasksRepositoryProvider).completeTask(task.id);
                        ref.invalidate(tasksListProvider);
                      },
                    ),
                  )),
              if (completed.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Text(l10n.plannerCompleted, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.xs),
                ...completed.map((task) => Card(
                      color: AppColors.softLavender,
                      child: ListTile(
                        leading: Icon(Icons.check_circle, color: AppColors.statusPositive),
                        title: Text(task.title, style: const TextStyle(decoration: TextDecoration.lineThrough)),
                      ),
                    )),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.plannerCouldNotLoad,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(tasksListProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }
}
