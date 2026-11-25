import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/tasks_providers.dart';

/// §11.3: Ratiba. Tasks work without any other module enabled.
class PlannerScreen extends ConsumerWidget {
  const PlannerScreen({super.key});

  Future<void> _addTask(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New task'),
        content: TextField(controller: controller, decoration: const InputDecoration(labelText: 'Title')),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: const Text('Add')),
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
    final tasksAsync = ref.watch(tasksListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Ratiba · Planner')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addTask(context, ref),
        child: const Icon(Icons.add),
      ),
      body: tasksAsync.when(
        data: (tasks) {
          final open = tasks.where((t) => t.status == 'open').toList();
          final completed = tasks.where((t) => t.status == 'completed').toList();
          if (tasks.isEmpty) {
            return const EmptyState(icon: Icons.task_alt_outlined, message: 'No tasks yet. Add one to get started.');
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              ...open.map((task) => Card(
                    child: CheckboxListTile(
                      title: Text(task.title),
                      value: false,
                      onChanged: (_) async {
                        await ref.read(tasksRepositoryProvider).completeTask(task.id);
                        ref.invalidate(tasksListProvider);
                      },
                    ),
                  )),
              if (completed.isNotEmpty) ...[
                const Divider(),
                Text('Completed', style: Theme.of(context).textTheme.titleSmall),
                ...completed.map((task) => ListTile(
                      title: Text(task.title, style: const TextStyle(decoration: TextDecoration.lineThrough)),
                    )),
              ],
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(child: Text('Could not load tasks. Please try again.')),
      ),
    );
  }
}
