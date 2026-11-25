import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/habits_providers.dart';
import 'data/habits_repository.dart';

/// §11.1 habits. Completion is logged per local day; a skipped day is shown
/// neutrally, never with shaming language (spec acceptance criterion).
class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  Future<void> _showAddHabitDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New daily habit'),
        content: TextField(controller: controller, decoration: const InputDecoration(labelText: 'Name')),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      await ref.read(habitsRepositoryProvider).createDailyHabit(name);
      ref.invalidate(habitsListProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(habitsListProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mazoea · Habits')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddHabitDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: habitsAsync.when(
        data: (habits) {
          if (habits.isEmpty) {
            return const EmptyState(
              icon: Icons.checklist_outlined,
              message: 'No habits yet. Add one to start tracking — streaks are optional and can be turned off.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: habits.length,
            itemBuilder: (context, index) => _HabitCard(habit: habits[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(child: Text('Could not load habits. Please try again.')),
      ),
    );
  }
}

class _HabitCard extends ConsumerStatefulWidget {
  const _HabitCard({required this.habit});
  final Habit habit;

  @override
  ConsumerState<_HabitCard> createState() => _HabitCardState();
}

class _HabitCardState extends ConsumerState<_HabitCard> {
  StreakInfo? _streak;
  bool? _doneToday;

  @override
  void initState() {
    super.initState();
    _loadStreak();
  }

  Future<void> _loadStreak() async {
    final streak = await ref.read(habitsRepositoryProvider).getStreak(widget.habit.id);
    if (mounted) setState(() => _streak = streak);
  }

  Future<void> _toggleDone() async {
    final newValue = !(_doneToday ?? false);
    setState(() => _doneToday = newValue);
    await ref.read(habitsRepositoryProvider).logToday(widget.habit.id, done: newValue);
    await _loadStreak();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(widget.habit.name),
        subtitle: widget.habit.streaksEnabled && _streak?.currentStreak != null
            ? Text('Current streak: ${_streak!.currentStreak} day(s)')
            : null,
        trailing: IconButton(
          icon: Icon(
            (_doneToday ?? false) ? Icons.check_circle : Icons.radio_button_unchecked,
            color: (_doneToday ?? false) ? AppColors.statusPositive : null,
          ),
          onPressed: _toggleDone,
        ),
      ),
    );
  }
}
