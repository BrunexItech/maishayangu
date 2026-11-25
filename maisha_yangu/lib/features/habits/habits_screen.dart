import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/habits_providers.dart';
import 'data/habits_repository.dart';

/// §11.1 habits. Completion is logged per local day; a skipped day is shown
/// neutrally, never with shaming language (spec acceptance criterion).
class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  Future<void> _showAddHabitDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.habitsNewDaily),
        content: TextField(controller: controller, decoration: InputDecoration(labelText: l10n.habitsName)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: Text(l10n.commonAdd),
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
    final l10n = AppLocalizations.of(context);
    final habitsAsync = ref.watch(habitsListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.habitsTitle)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddHabitDialog(context, ref),
        child: const Icon(Icons.add),
      ),
      body: habitsAsync.when(
        data: (habits) {
          if (habits.isEmpty) {
            return EmptyState(icon: Icons.checklist_outlined, message: l10n.habitsNoneYet);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: habits.length,
            itemBuilder: (context, index) => _HabitCard(habit: habits[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.habitsCouldNotLoad)),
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
    final l10n = AppLocalizations.of(context);
    return Card(
      child: ListTile(
        title: Text(widget.habit.name),
        subtitle: widget.habit.streaksEnabled && _streak?.currentStreak != null
            ? Text(l10n.habitsCurrentStreak(_streak!.currentStreak.toString()))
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
