import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/cycle_providers.dart';

/// §11.1-11.3 Cycle History — the reverse-chronological list; tapping an
/// entry opens Cycle Entry Details (§11.3) for review/edit/delete.
class CycleHistoryScreen extends ConsumerWidget {
  const CycleHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final logsAsync = ref.watch(cycleLogsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.cycleHistoryTitle)),
      body: logsAsync.when(
        data: (logs) {
          if (logs.isEmpty) return EmptyState(icon: Icons.history, message: l10n.cycleHistoryNoneYet);
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: logs.length,
            itemBuilder: (context, index) {
              final log = logs[index];
              final cycleLength = index + 1 < logs.length ? log.periodStart.difference(logs[index + 1].periodStart).inDays.abs() : null;
              final duration = log.periodEnd != null ? log.periodEnd!.difference(log.periodStart).inDays + 1 : null;
              return Card(
                child: ListTile(
                  leading: CircleAvatar(backgroundColor: AppColors.menstrualAccent, child: Icon(Icons.water_drop, color: AppColors.periodIndicator)),
                  title: Text('${log.periodStart.day}/${log.periodStart.month}/${log.periodStart.year}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text([
                    if (duration != null) l10n.cycleHistoryDuration(l10n.cycleDaysUnit('$duration')),
                    if (cycleLength != null) l10n.cycleHistoryCycleLength(l10n.cycleDaysUnit('$cycleLength')),
                  ].join(' · ')),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/cycle/history/${log.id}'),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.commonCouldNotLoad,
          action: OutlinedButton.icon(onPressed: () => ref.invalidate(cycleLogsProvider), icon: const Icon(Icons.refresh), label: Text(l10n.commonRetry)),
        ),
      ),
    );
  }
}
