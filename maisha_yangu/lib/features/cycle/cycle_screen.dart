import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import '../../app/state/app_preferences.dart';
import 'data/cycle_providers.dart';
import 'domain/cycle_prediction.dart';

/// §8 Mzunguko. Entirely local-only (see cycle_repository.dart) — no
/// network call anywhere in this feature. Discreet mode (§4.2, §8) renames
/// this to a neutral "Calendar" in its own app bar; the module is off by
/// default and must be explicitly turned on (§8).
class CycleScreen extends ConsumerWidget {
  const CycleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final enabled = ref.watch(cycleModuleEnabledProvider);
    final discreet = ref.watch(discreetModeProvider);
    final title = discreet ? l10n.cycleDiscreetTitle : l10n.cycleTitle;

    if (!enabled) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.cycleOptInTitle, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.md),
              Text(l10n.cycleOptInBody, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton(
                onPressed: () => ref.read(cycleModuleEnabledProvider.notifier).state = true,
                child: Text(l10n.cycleOptInEnable),
              ),
            ],
          ),
        ),
      );
    }

    return _CycleHome(title: title);
  }
}

class _CycleHome extends ConsumerWidget {
  const _CycleHome({required this.title});
  final String title;

  Future<void> _logPeriod(BuildContext context, WidgetRef ref) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    await ref.read(cycleRepositoryProvider).logPeriodStart(picked);
    ref.invalidate(cycleLogsProvider);
    ref.invalidate(cyclePredictionProvider);
    ref.invalidate(cycleHealthFlagsProvider);
  }

  Future<void> _confirmDeleteAll(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.cycleDeleteConfirmTitle),
        content: Text(l10n.cycleDeleteConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.statusNegative, foregroundColor: Colors.white),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.profileDeleteEverything),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(cycleRepositoryProvider).deleteAllCycleData();
    ref.invalidate(cycleLogsProvider);
    ref.invalidate(cyclePredictionProvider);
    ref.invalidate(cycleHealthFlagsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final logsAsync = ref.watch(cycleLogsProvider);
    final predictionAsync = ref.watch(cyclePredictionProvider);
    final flagsAsync = ref.watch(cycleHealthFlagsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDeleteAll(context, ref),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _logPeriod(context, ref),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          predictionAsync.when(
            data: (prediction) => _PredictionCard(prediction: prediction),
            loading: () => const LinearProgressIndicator(),
            error: (error, stackTrace) => const SizedBox.shrink(),
          ),
          flagsAsync.when(
            data: (flags) => flags.hasAnyFlag
                ? Card(
                    color: AppColors.statusWarning.withValues(alpha: 0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Text(l10n.cycleHealthFlagMessage),
                    ),
                  )
                : const SizedBox.shrink(),
            loading: () => const SizedBox.shrink(),
            error: (error, stackTrace) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.md),
          logsAsync.when(
            data: (logs) {
              if (logs.isEmpty) {
                return EmptyState(icon: Icons.calendar_today_outlined, message: l10n.cycleNoLogsYet);
              }
              return Column(
                children: logs
                    .map((log) => Card(
                          child: ListTile(
                            title: Text('${log.periodStart.day}/${log.periodStart.month}/${log.periodStart.year}'),
                          ),
                        ))
                    .toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _PredictionCard extends StatelessWidget {
  const _PredictionCard({required this.prediction});
  final CyclePrediction prediction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!prediction.hasEnoughData) {
      return Card(
        child: Padding(padding: const EdgeInsets.all(AppSpacing.md), child: Text(l10n.cycleNeedMoreData)),
      );
    }

    final next = prediction.nextPeriodEstimate!;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.cycleNextPeriodEstimate('${next.day}/${next.month}/${next.year}', prediction.windowDays.toString()),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (prediction.isIrregular) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(l10n.cycleIrregularNotice, style: Theme.of(context).textTheme.bodySmall),
            ],
            if (prediction.fertileWindowEnabled && prediction.fertileWindowStart != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.cycleFertileWindow(
                  '${prediction.fertileWindowStart!.day}/${prediction.fertileWindowStart!.month}',
                  '${prediction.fertileWindowEnd!.day}/${prediction.fertileWindowEnd!.month}',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              Text(l10n.cycleNotContraception, style: Theme.of(context).textTheme.labelSmall),
            ],
          ],
        ),
      ),
    );
  }
}
