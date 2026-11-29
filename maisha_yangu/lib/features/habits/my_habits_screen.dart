import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/habits_providers.dart';
import 'data/habits_repository.dart';
import 'domain/habit_icons.dart';

const _kCategories = ['Health', 'Fitness', 'Mindfulness', 'Productivity', 'Personal Care', 'Learning', 'Lifestyle'];

/// §7 My Habits — search, category filter, and per-habit management
/// (edit/pause/resume/archive/delete). Archived habits are reachable here
/// via a toggle, never shown in the active list by default.
class MyHabitsScreen extends ConsumerStatefulWidget {
  const MyHabitsScreen({super.key});

  @override
  ConsumerState<MyHabitsScreen> createState() => _MyHabitsScreenState();
}

class _MyHabitsScreenState extends ConsumerState<MyHabitsScreen> {
  String? _category;
  String _query = '';
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final habitsAsync = ref.watch(_showArchived ? archivedHabitsListProvider : habitsListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.habitsMyHabits),
        actions: [
          IconButton(
            icon: Icon(_showArchived ? Icons.inventory_2 : Icons.inventory_2_outlined),
            tooltip: l10n.habitsShowArchived,
            onPressed: () => setState(() => _showArchived = !_showArchived),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => context.push('/habits/add'), child: const Icon(Icons.add)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: l10n.habitsSearchHint,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.control)),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: ChoiceChip(label: Text(l10n.commonAll), selected: _category == null, onSelected: (_) => setState(() => _category = null)),
                ),
                for (final c in _kCategories)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: ChoiceChip(label: Text(c), selected: _category == c, onSelected: (v) => setState(() => _category = v ? c : null)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: habitsAsync.when(
              data: (habits) {
                final filtered = habits.where((h) {
                  if (_category != null && h.category != _category) return false;
                  if (_query.isNotEmpty && !h.name.toLowerCase().contains(_query.toLowerCase())) return false;
                  return true;
                }).toList();
                if (filtered.isEmpty) {
                  return EmptyState(
                    icon: Icons.checklist_outlined,
                    message: _showArchived ? l10n.habitsNoArchivedHabits : l10n.habitsNoneYetLong,
                    action: _showArchived ? null : FilledButton(onPressed: () => context.push('/habits/add'), child: Text(l10n.habitsCreateFirst)),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) => _HabitRow(habit: filtered[index]),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => EmptyState(
                icon: Icons.cloud_off_outlined,
                message: l10n.habitsCouldNotLoad,
                action: OutlinedButton.icon(
                  onPressed: () => ref.invalidate(_showArchived ? archivedHabitsListProvider : habitsListProvider),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.commonRetry),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitRow extends ConsumerWidget {
  const _HabitRow({required this.habit});
  final Habit habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: AppColors.habitsAccent, child: Icon(habitIconFor(habit.icon), color: AppColors.deepPurple)),
        title: Text(habit.name),
        subtitle: Text('${habit.category ?? ''} · ${habit.frequency.label()}'.trim()),
        trailing: PopupMenuButton<String>(
          onSelected: (action) async {
            final repo = ref.read(habitsRepositoryProvider);
            switch (action) {
              case 'edit':
                if (context.mounted) context.push('/habits/${habit.id}/edit', extra: habit);
                return;
              case 'pause':
                await repo.updateHabit(habit.id, status: 'paused');
              case 'resume':
                await repo.updateHabit(habit.id, status: 'active');
              case 'archive':
                await repo.updateHabit(habit.id, status: 'archived');
              case 'delete':
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(l10n.habitsDeleteConfirmTitle),
                    content: Text(l10n.habitsDeleteConfirmBody),
                    actions: [
                      TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
                      FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonDelete)),
                    ],
                  ),
                );
                if (confirmed != true) return;
                await repo.deleteHabit(habit.id);
            }
            invalidateAllHabitsData(ref);
          },
          itemBuilder: (context) => [
            PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
            if (habit.status == 'active') PopupMenuItem(value: 'pause', child: Text(l10n.habitsPause)),
            if (habit.status == 'paused') PopupMenuItem(value: 'resume', child: Text(l10n.habitsResume)),
            if (habit.status != 'archived') PopupMenuItem(value: 'archive', child: Text(l10n.habitsArchive)),
            PopupMenuItem(value: 'delete', child: Text(l10n.commonDelete)),
          ],
        ),
        onTap: () => context.push('/habits/${habit.id}'),
      ),
    );
  }
}
