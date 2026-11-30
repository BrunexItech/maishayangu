import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/planner_providers.dart';
import 'domain/planner_enums.dart';

const _reflectionPromptKeys = ['wentWell', 'notCompleted', 'nextWeekPriority', 'distracted', 'improve', 'grateful'];

/// §14 — Weekly Review: an actual summary from real records, optional
/// reflection prompts, and next-week planning (reschedule only on request).
class WeeklyReviewScreen extends ConsumerStatefulWidget {
  const WeeklyReviewScreen({super.key});

  @override
  ConsumerState<WeeklyReviewScreen> createState() => _WeeklyReviewScreenState();
}

class _WeeklyReviewScreenState extends ConsumerState<WeeklyReviewScreen> {
  late DateTime _weekStart = _mostRecentMonday();
  final Map<String, TextEditingController> _controllers = {for (final k in _reflectionPromptKeys) k: TextEditingController()};
  bool _loaded = false;

  DateTime _mostRecentMonday() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).subtract(Duration(days: now.weekday - 1));
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _promptLabel(AppLocalizations l10n, String key) => switch (key) {
        'wentWell' => l10n.plannerPromptWentWell,
        'notCompleted' => l10n.plannerPromptNotCompleted,
        'nextWeekPriority' => l10n.plannerPromptNextWeekPriority,
        'distracted' => l10n.plannerPromptDistracted,
        'improve' => l10n.plannerPromptImprove,
        _ => l10n.plannerPromptGrateful,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final weekEnd = _weekStart.add(const Duration(days: 7));
    final tasksAsync = ref.watch(allTasksProvider);
    final reviewAsync = ref.watch(weeklyReviewProvider(_weekStart));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.plannerWeeklyReviewTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setState(() { _weekStart = _weekStart.subtract(const Duration(days: 7)); _loaded = false; })),
              Text('${_weekStart.day}/${_weekStart.month} – ${weekEnd.subtract(const Duration(days: 1)).day}/${weekEnd.month}', style: Theme.of(context).textTheme.titleMedium),
              IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setState(() { _weekStart = _weekStart.add(const Duration(days: 7)); _loaded = false; })),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          tasksAsync.when(
            data: (tasks) {
              final weekTasks = tasks.where((t) => t.dueAt != null && t.dueAt!.isAfter(_weekStart.subtract(const Duration(seconds: 1))) && t.dueAt!.isBefore(weekEnd)).toList();
              final completed = weekTasks.where((t) => t.status == TaskStatus.completed).length;
              final overdue = weekTasks.where((t) => t.isOverdue).length;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Stat(value: '${weekTasks.length}', label: l10n.plannerStatPlanned),
                      _Stat(value: '$completed', label: l10n.plannerStatCompleted),
                      _Stat(value: '${weekTasks.length - completed}', label: l10n.plannerStatUnfinished),
                      _Stat(value: '$overdue', label: l10n.plannerStatOverdue),
                    ],
                  ),
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.plannerReflectionTitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          reviewAsync.when(
            data: (review) {
              if (!_loaded) {
                for (final key in _reflectionPromptKeys) {
                  _controllers[key]!.text = review.reflection[key] ?? '';
                }
                _loaded = true;
              }
              return Column(
                children: [
                  for (final key in _reflectionPromptKeys) ...[
                    Text(_promptLabel(l10n, key), style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 4),
                    TextField(controller: _controllers[key], maxLines: 2, decoration: const InputDecoration(border: OutlineInputBorder())),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: () async {
                        final reflection = {for (final k in _reflectionPromptKeys) k: _controllers[k]!.text.trim()}..removeWhere((k, v) => v.isEmpty);
                        await ref.read(plannerRepositoryProvider).saveWeeklyReview(_weekStart, reflection);
                        ref.invalidate(weeklyReviewProvider(_weekStart));
                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.commonSaved)));
                      },
                      child: Text(l10n.commonSave),
                    ),
                  ),
                ],
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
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
        Text(label, style: Theme.of(context).textTheme.bodySmall, textAlign: TextAlign.center),
      ],
    );
  }
}
