import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/health_providers.dart';
import 'data/health_repository.dart';
import 'domain/bp_thresholds.dart';
import 'widgets/bp_line_chart.dart';

/// Combines BP Overview + BP History + BP Trends into one screen (allowed
/// per spec's "screens may be combined where it improves usability") since
/// all three show the same underlying [bpMeasurementsProvider] data at
/// different granularities — a tabbed single screen avoids three near-empty
/// pages for a new user with one reading.
class BloodPressureScreen extends ConsumerWidget {
  const BloodPressureScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final bpAsync = ref.watch(bpMeasurementsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.healthBpOverviewTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: l10n.healthBpInterpretationTitle,
            onPressed: () => _showInterpretation(context, l10n),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/health/bp/record'),
        child: const Icon(Icons.add),
      ),
      body: bpAsync.when(
        data: (measurements) {
          if (measurements.isEmpty) {
            return EmptyState(
              icon: Icons.favorite_outline,
              message: l10n.healthBpNoHistory,
              action: FilledButton(onPressed: () => context.push('/health/bp/record'), child: Text(l10n.healthBpRecordNewReading)),
            );
          }
          final sorted = [...measurements]..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(bpMeasurementsProvider),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                if (sorted.length >= 2) ...[
                  _Card(
                    title: l10n.healthBpTrendsTitle,
                    child: BpLineChart(
                      points: sorted.reversed
                          .map((m) => BpChartPoint(
                                date: m.measuredAt,
                                systolic: (m.valueJson['systolic'] as num).toInt(),
                                diastolic: (m.valueJson['diastolic'] as num).toInt(),
                              ))
                          .toList(),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ] else
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: Text(l10n.healthBpNotEnoughForChart, style: Theme.of(context).textTheme.bodySmall),
                  ),
                Text(l10n.healthBpHistoryTitle, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSpacing.sm),
                for (final m in sorted) _BpHistoryTile(measurement: m),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.healthCouldNotLoad,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(bpMeasurementsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }

  void _showInterpretation(BuildContext context, AppLocalizations l10n) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.healthBpInterpretationTitle, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.healthBpInterpretationIntro),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.healthBpFollowUpTitle, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.healthBpTechniqueBody),
          ],
        ),
      ),
    );
  }
}

class _BpHistoryTile extends ConsumerWidget {
  const _BpHistoryTile({required this.measurement});
  final HealthMeasurement measurement;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final systolic = (measurement.valueJson['systolic'] as num).toInt();
    final diastolic = (measurement.valueJson['diastolic'] as num).toInt();
    final classification = classifyBloodPressure(systolic, diastolic);
    final color = classification.band == BpBand.high
        ? AppColors.statusNegative
        : classification.band == BpBand.raised
            ? Colors.orange
            : AppColors.secondary;
    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withValues(alpha: 0.12), child: Icon(Icons.favorite, color: color)),
        title: Text('$systolic/$diastolic mmHg', style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          '${measurement.measuredAt.day}/${measurement.measuredAt.month}/${measurement.measuredAt.year} · ${classification.band.name}'
          '${measurement.notes != null && measurement.notes!.isNotEmpty ? '\n${measurement.notes}' : ''}',
        ),
        isThreeLine: measurement.notes != null && measurement.notes!.isNotEmpty,
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: l10n.healthBpDelete,
          onPressed: () => _confirmDelete(context, ref, l10n),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref, AppLocalizations l10n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.healthBpDeleteConfirmTitle),
        content: Text(l10n.healthBpDeleteConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonDelete)),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(healthRepositoryProvider).deleteMeasurement(measurement.id);
    invalidateAllHealthData(ref);
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSpacing.sm),
            child,
          ],
        ),
      ),
    );
  }
}
