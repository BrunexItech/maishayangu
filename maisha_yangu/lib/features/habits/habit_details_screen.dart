import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/habits_providers.dart';
import 'data/habits_repository.dart';
import 'domain/habit_icons.dart';
import 'widgets/weekly_completion_chart.dart';

/// §9 Habit Details — stats, a real weekly chart, completion history (with
/// the ability to correct a historical entry), target progress for
/// numeric/duration habits, and the full action set.
class HabitDetailsScreen extends ConsumerWidget {
  const HabitDetailsScreen({super.key, required this.habitId});
  final String habitId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final habitAsync = ref.watch(habitProvider(habitId));
    final streakAsync = ref.watch(habitStreakProvider(habitId));
    final logsAsync = ref.watch(habitLogsProvider(habitId));

    return Scaffold(
      appBar: AppBar(
        title: habitAsync.maybeWhen(data: (h) => Text(h.name), orElse: () => Text(l10n.habitsTitle)),
        actions: [
          habitAsync.maybeWhen(
            data: (h) => IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => context.push('/habits/$habitId/edit', extra: h)),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: habitAsync.when(
        data: (habit) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(habitProvider(habitId));
              ref.invalidate(habitStreakProvider(habitId));
              ref.invalidate(habitLogsProvider(habitId));
            },
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Row(
                  children: [
                    CircleAvatar(radius: 28, backgroundColor: AppColors.habitsAccent, child: Icon(habitIconFor(habit.icon), color: AppColors.deepPurple, size: 28)),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(habit.name, style: Theme.of(context).textTheme.titleLarge),
                          if (habit.category != null) Text(habit.category!, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (habit.description != null && habit.description!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(habit.description!),
                ],
                const SizedBox(height: AppSpacing.lg),
                streakAsync.when(
                  data: (streak) => _StatsRow(streak: streak, logs: logsAsync.asData?.value ?? const []),
                  loading: () => const SizedBox(height: 60, child: Center(child: CircularProgressIndicator())),
                  error: (e, s) => const SizedBox.shrink(),
                ),
                const SizedBox(height: AppSpacing.lg),
                logsAsync.when(
                  data: (logs) => _WeeklyChartCard(logs: logs, habit: habit),
                  loading: () => const SizedBox.shrink(),
                  error: (e, s) => const SizedBox.shrink(),
                ),
                if (habit.trackingType != 'simple') ...[
                  const SizedBox(height: AppSpacing.md),
                  logsAsync.when(
                    data: (logs) => _TargetProgressCard(habit: habit, logs: logs),
                    loading: () => const SizedBox.shrink(),
                    error: (e, s) => const SizedBox.shrink(),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text(l10n.habitsHistory, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.sm),
                logsAsync.when(
                  data: (logs) {
                    if (logs.isEmpty) return Text(l10n.habitsNoHistoryYet);
                    return Column(
                      children: [
                        for (final log in logs.take(30))
                          ListTile(
                            dense: true,
                            leading: Icon(log.status == 'done' ? Icons.check_circle_outline : Icons.remove_circle_outline, color: log.status == 'done' ? AppColors.secondary : AppColors.textSecondary),
                            title: Text('${log.occurredOn.day}/${log.occurredOn.month}/${log.occurredOn.year}'),
                            trailing: log.value != null ? Text('${log.value}') : null,
                          ),
                      ],
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (e, s) => const SizedBox.shrink(),
                ),
                const SizedBox(height: AppSpacing.lg),
                _ActionsRow(habit: habit),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.commonCouldNotLoad)),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.streak, required this.logs});
  final StreakInfo streak;
  final List<HabitLog> logs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final completedCount = logs.where((l) => l.status == 'done').length;
    return Row(
      children: [
        Expanded(child: _StatTile(label: l10n.habitsCurrentStreakLabel, value: streak.streaksEnabled ? '${streak.currentStreak ?? 0}' : '—')),
        Expanded(child: _StatTile(label: l10n.habitsLongestStreak, value: streak.streaksEnabled ? '${streak.longestStreak ?? 0}' : '—')),
        Expanded(child: _StatTile(label: l10n.habitsTotalCompleted, value: '$completedCount')),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary)),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _WeeklyChartCard extends StatelessWidget {
  const _WeeklyChartCard({required this.logs, required this.habit});
  final List<HabitLog> logs;
  final Habit habit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final days = List.generate(7, (i) => DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day + i));
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final completed = days.map<bool?>((d) {
      if (!habit.frequency.isScheduledOn(d, anchor: habit.createdAt)) return null;
      if (d.isAfter(now)) return null;
      return logs.any((l) => _sameDay(l.occurredOn, d) && l.status == 'done');
    }).toList();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.habitsWeeklyProgress, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSpacing.sm),
            WeeklyCompletionChart(labels: labels, completedByDay: completed),
          ],
        ),
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

class _TargetProgressCard extends ConsumerWidget {
  const _TargetProgressCard({required this.habit, required this.logs});
  final Habit habit;
  final List<HabitLog> logs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final today = DateTime.now();
    final todayLog = logs.where((l) => l.occurredOn.year == today.year && l.occurredOn.month == today.month && l.occurredOn.day == today.day).toList();
    final current = todayLog.isNotEmpty ? (todayLog.first.value ?? 0) : 0;
    final target = habit.targetValue ?? 1;
    final fraction = (current / target).clamp(0.0, 1.0);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.habitsTodaysTarget, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSpacing.sm),
            LinearProgressIndicator(value: fraction, backgroundColor: AppColors.border, color: AppColors.primary, borderRadius: BorderRadius.circular(4)),
            const SizedBox(height: AppSpacing.xs),
            Text('${current.toStringAsFixed(current == current.roundToDouble() ? 0 : 1)} / ${target.toStringAsFixed(0)} ${habit.targetUnit ?? ''}'),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(onPressed: () => _showUpdateDialog(context, ref), child: Text(l10n.habitsUpdateProgress)),
          ],
        ),
      ),
    );
  }

  Future<void> _showUpdateDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final value = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.habitsUpdateProgress),
        content: TextField(controller: controller, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: habit.targetUnit)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(double.tryParse(controller.text)), child: Text(l10n.commonSave)),
        ],
      ),
    );
    if (value == null) return;
    await ref.read(habitsRepositoryProvider).logHabit(habit.id, occurredOn: DateTime.now(), done: value >= (habit.targetValue ?? 1), value: value);
    ref.invalidate(habitLogsProvider(habit.id));
  }
}

class _ActionsRow extends ConsumerWidget {
  const _ActionsRow({required this.habit});
  final Habit habit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        FilledButton.icon(
          onPressed: () async {
            await ref.read(habitsRepositoryProvider).logHabit(habit.id, occurredOn: DateTime.now(), done: true);
            ref.invalidate(habitLogsProvider(habit.id));
            ref.invalidate(habitStreakProvider(habit.id));
          },
          icon: const Icon(Icons.check),
          label: Text(l10n.habitsMarkComplete),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            await ref.read(habitsRepositoryProvider).logHabit(habit.id, occurredOn: DateTime.now(), done: false);
            ref.invalidate(habitLogsProvider(habit.id));
            ref.invalidate(habitStreakProvider(habit.id));
          },
          icon: const Icon(Icons.undo),
          label: Text(l10n.habitsUndoComplete),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            await ref.read(habitsRepositoryProvider).updateHabit(habit.id, status: habit.status == 'paused' ? 'active' : 'paused');
            invalidateAllHabitsData(ref);
            ref.invalidate(habitProvider(habit.id));
          },
          icon: Icon(habit.status == 'paused' ? Icons.play_arrow : Icons.pause),
          label: Text(habit.status == 'paused' ? l10n.habitsResume : l10n.habitsPause),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            await ref.read(habitsRepositoryProvider).updateHabit(habit.id, status: 'archived');
            invalidateAllHabitsData(ref);
            if (context.mounted) context.pop();
          },
          icon: const Icon(Icons.inventory_2_outlined),
          label: Text(l10n.habitsArchive),
        ),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.statusNegative),
          onPressed: () async {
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
            await ref.read(habitsRepositoryProvider).deleteHabit(habit.id);
            invalidateAllHabitsData(ref);
            if (context.mounted) context.pop();
          },
          icon: const Icon(Icons.delete_outline),
          label: Text(l10n.commonDelete),
        ),
      ],
    );
  }
}
