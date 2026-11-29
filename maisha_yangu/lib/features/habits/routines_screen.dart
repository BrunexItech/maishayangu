import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/habits_providers.dart';
import 'data/routines_repository.dart';

/// §10 Routine Overview — lists the user's routines with real progress
/// (today's completed steps, if a session is in progress) and a start
/// action; edit opens the same builder used to create one.
class RoutinesScreen extends ConsumerWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final routinesAsync = ref.watch(routinesListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.habitsRoutinesTitle)),
      floatingActionButton: FloatingActionButton(onPressed: () => context.push('/habits/routines/builder'), child: const Icon(Icons.add)),
      body: routinesAsync.when(
        data: (routines) {
          if (routines.isEmpty) {
            return EmptyState(
              icon: Icons.checklist_outlined,
              message: l10n.habitsNoRoutinesYet,
              action: FilledButton(onPressed: () => context.push('/habits/routines/builder'), child: Text(l10n.habitsCreateRoutine)),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: routines.length,
            itemBuilder: (context, index) => _RoutineCard(routine: routines[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.commonCouldNotLoad,
          action: OutlinedButton.icon(onPressed: () => ref.invalidate(routinesListProvider), icon: const Icon(Icons.refresh), label: Text(l10n.commonRetry)),
        ),
      ),
    );
  }
}

class _RoutineCard extends ConsumerWidget {
  const _RoutineCard({required this.routine});
  final Routine routine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(backgroundColor: AppColors.softLavender, child: const Icon(Icons.checklist_outlined, color: AppColors.primary)),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(routine.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      Text(
                        l10n.habitsRoutineStepsCount(routine.steps.length, routine.estimatedDurationMinutes),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (action) async {
                    if (action == 'edit') {
                      if (context.mounted) context.push('/habits/routines/builder', extra: routine.id);
                    } else if (action == 'delete') {
                      await ref.read(routinesRepositoryProvider).deleteRoutine(routine.id);
                      invalidateAllHabitsData(ref);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(value: 'edit', child: Text(l10n.commonEdit)),
                    PopupMenuItem(value: 'delete', child: Text(l10n.commonDelete)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () async {
                  final active = await ref.read(habitsLocalRepositoryProvider).getActiveExecution(routine.id);
                  String executionId;
                  if (active != null) {
                    executionId = active.id;
                  } else {
                    executionId = await ref.read(habitsLocalRepositoryProvider).startExecution(routine.id);
                  }
                  if (context.mounted) context.push('/habits/routines/${routine.id}/execute', extra: executionId);
                },
                child: Text(l10n.habitsStart),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
