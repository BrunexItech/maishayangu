import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/cycle_providers.dart';

/// §11.3-11.5/§14 Cycle Entry Details — review, edit and delete a single
/// logged period, with its daily flow and symptoms, all in one place.
/// Editing routes to [LogPeriodScreen] with this record's id/values;
/// deletion requires explicit confirmation (§11.5).
class CycleEntryDetailsScreen extends ConsumerWidget {
  const CycleEntryDetailsScreen({super.key, required this.cycleLogId});

  final String cycleLogId;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.entryDetailsDeleteTitle),
        content: Text(l10n.entryDetailsDeleteBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.statusNegative, foregroundColor: Colors.white),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.entryDetailsDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(cycleRepositoryProvider).deletePeriod(cycleLogId);
    invalidateAllCycleData(ref);
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final logsAsync = ref.watch(cycleLogsProvider);
    final flowsAsync = ref.watch(cycleDailyFlowsProvider(cycleLogId));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.entryDetailsTitle),
        actions: [
          logsAsync.maybeWhen(
            data: (logs) {
              final log = logs.where((l) => l.id == cycleLogId).firstOrNull;
              if (log == null) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.edit_outlined),
                tooltip: l10n.entryDetailsEdit,
                onPressed: () => context.push('/cycle/log', extra: {
                  'id': log.id,
                  'start': log.periodStart,
                  'end': log.periodEnd,
                  'notes': log.notes,
                }),
              );
            },
            orElse: () => const SizedBox.shrink(),
          ),
          IconButton(icon: const Icon(Icons.delete_outline), tooltip: l10n.entryDetailsDelete, onPressed: () => _confirmDelete(context, ref)),
        ],
      ),
      body: logsAsync.when(
        data: (logs) {
          final log = logs.where((l) => l.id == cycleLogId).firstOrNull;
          if (log == null) return Center(child: Text(l10n.entryDetailsNotFound));
          final duration = log.periodEnd != null ? log.periodEnd!.difference(log.periodStart).inDays + 1 : null;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _DetailRow(label: l10n.entryDetailsStartDate, value: '${log.periodStart.day}/${log.periodStart.month}/${log.periodStart.year}'),
                      _DetailRow(
                        label: l10n.entryDetailsEndDate,
                        value: log.periodEnd != null ? '${log.periodEnd!.day}/${log.periodEnd!.month}/${log.periodEnd!.year}' : l10n.logPeriodYesOngoing,
                      ),
                      if (duration != null) _DetailRow(label: l10n.entryDetailsDuration, value: l10n.cycleDaysUnit('$duration')),
                      if (log.notes != null && log.notes!.isNotEmpty) _DetailRow(label: l10n.logPeriodNotes, value: log.notes!),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(l10n.entryDetailsDailyFlow, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: AppSpacing.sm),
              flowsAsync.when(
                data: (flows) => flows.isEmpty
                    ? Text(l10n.entryDetailsNoFlowRecorded, style: Theme.of(context).textTheme.bodySmall)
                    : Column(
                        children: [
                          for (final flow in flows)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.water_drop, color: AppColors.periodIndicator),
                              title: Text('${flow.date.day}/${flow.date.month}/${flow.date.year}'),
                              trailing: Text(flow.flowIntensity),
                            ),
                        ],
                      ),
                loading: () => const LinearProgressIndicator(),
                error: (e, s) => Text(l10n.commonCouldNotLoad),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text(l10n.commonCouldNotLoad)),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          Flexible(child: Text(value, textAlign: TextAlign.right, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }
}
