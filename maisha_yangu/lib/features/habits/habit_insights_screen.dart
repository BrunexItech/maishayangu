import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/habits_providers.dart';
import 'data/habits_repository.dart';
import 'widgets/weekly_completion_chart.dart';

/// §13 Habit Insights — real statistics computed from recorded logs only.
/// §16 "do not fabricate... only display insights supported by stored
/// data" — every card below either shows a real number or doesn't render.
class HabitInsightsScreen extends ConsumerWidget {
  const HabitInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final habitsAsync = ref.watch(habitsListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.habitInsightsTitle)),
      body: habitsAsync.when(
        data: (habits) {
          if (habits.isEmpty) {
            return EmptyState(icon: Icons.insights_outlined, message: l10n.habitInsightsEmpty);
          }
          return FutureBuilder<Map<String, List<HabitLog>>>(
            future: _loadAllLogs(ref, habits),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final logsByHabit = snapshot.data!;
              final allLogs = logsByHabit.values.expand((l) => l).toList();
              if (allLogs.isEmpty) {
                return EmptyState(icon: Icons.insights_outlined, message: l10n.habitInsightsEmpty);
              }

              final now = DateTime.now();
              final weekAgo = now.subtract(const Duration(days: 7));
              final monthAgo = now.subtract(const Duration(days: 30));
              final weekLogs = allLogs.where((l) => l.occurredOn.isAfter(weekAgo));
              final monthLogs = allLogs.where((l) => l.occurredOn.isAfter(monthAgo));
              final weekDone = weekLogs.where((l) => l.status == 'done').length;
              final weekTotal = weekLogs.length;
              final monthDone = monthLogs.where((l) => l.status == 'done').length;
              final monthTotal = monthLogs.length;

              // Most/least consistent habit by completion rate (needs >=3 logged days to be meaningful).
              String? mostConsistent;
              String? leastConsistent;
              double? bestRate;
              double? worstRate;
              for (final habit in habits) {
                final logs = logsByHabit[habit.id] ?? [];
                if (logs.length < 3) continue;
                final rate = logs.where((l) => l.status == 'done').length / logs.length;
                if (bestRate == null || rate > bestRate) {
                  bestRate = rate;
                  mostConsistent = habit.name;
                }
                if (worstRate == null || rate < worstRate) {
                  worstRate = rate;
                  leastConsistent = habit.name;
                }
              }

              // Best day of week (needs enough data across distinct days).
              final doneByWeekday = <int, int>{};
              for (final l in allLogs.where((l) => l.status == 'done')) {
                doneByWeekday[l.occurredOn.weekday] = (doneByWeekday[l.occurredOn.weekday] ?? 0) + 1;
              }
              String? bestDay;
              if (doneByWeekday.length >= 2) {
                final topEntry = doneByWeekday.entries.reduce((a, b) => a.value >= b.value ? a : b);
                const names = ['', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
                bestDay = names[topEntry.key];
              }

              return ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  Row(
                    children: [
                      Expanded(child: _StatCard(label: l10n.habitInsightsThisWeek, value: weekTotal == 0 ? '—' : '${((weekDone / weekTotal) * 100).round()}%')),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: _StatCard(label: l10n.habitInsightsThisMonth, value: monthTotal == 0 ? '—' : '${((monthDone / monthTotal) * 100).round()}%')),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.habitInsightsWeeklyChart, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: AppSpacing.sm),
                          _buildWeeklyChart(allLogs),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (mostConsistent != null) _InsightTile(icon: Icons.emoji_events_outlined, text: l10n.habitInsightsMostConsistent(mostConsistent)),
                  if (leastConsistent != null && leastConsistent != mostConsistent) _InsightTile(icon: Icons.info_outline, text: l10n.habitInsightsLeastConsistent(leastConsistent)),
                  if (bestDay != null) _InsightTile(icon: Icons.calendar_today_outlined, text: l10n.habitInsightsBestDay(bestDay)),
                  if (mostConsistent == null && bestDay == null) Text(l10n.habitInsightsNeedMoreData),
                ],
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text(l10n.commonCouldNotLoad)),
      ),
    );
  }

  Future<Map<String, List<HabitLog>>> _loadAllLogs(WidgetRef ref, List<Habit> habits) async {
    final repo = ref.read(habitsRepositoryProvider);
    final result = <String, List<HabitLog>>{};
    final from = DateTime.now().subtract(const Duration(days: 60));
    for (final h in habits) {
      result[h.id] = await repo.listHabitLogs(h.id, from: from);
    }
    return result;
  }

  Widget _buildWeeklyChart(List<HabitLog> allLogs) {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final days = List.generate(7, (i) => DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day + i));
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final completed = days.map<bool?>((d) {
      if (d.isAfter(now)) return null;
      final dayLogs = allLogs.where((l) => l.occurredOn.year == d.year && l.occurredOn.month == d.month && l.occurredOn.day == d.day);
      if (dayLogs.isEmpty) return false;
      return dayLogs.any((l) => l.status == 'done');
    }).toList();
    return WeeklyCompletionChart(labels: labels, completedByDay: completed);
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary)),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.labelSmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }
}
