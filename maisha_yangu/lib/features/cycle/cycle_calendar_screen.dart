import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/cycle_providers.dart';
import 'domain/cycle_prediction.dart';
import 'widgets/cycle_calendar_grid.dart';

/// §6 Cycle Calendar — a real, interactive, data-driven calendar (not a
/// static grid). Tapping a date opens Daily Cycle Details (§6.4) and also
/// shows an inline selected-date summary (§6.5) without leaving the screen.
class CycleCalendarScreen extends ConsumerStatefulWidget {
  const CycleCalendarScreen({super.key});

  @override
  ConsumerState<CycleCalendarScreen> createState() => _CycleCalendarScreenState();
}

class _CycleCalendarScreenState extends ConsumerState<CycleCalendarScreen> {
  DateTime _displayedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final logsAsync = ref.watch(cycleLogsProvider);
    final predictionAsync = ref.watch(cyclePredictionProvider);
    final symptomsAsync = ref.watch(cycleAllSymptomsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.cycleCalendarTitle)),
      body: logsAsync.when(
        data: (logs) => predictionAsync.when(
          data: (prediction) {
            final periods = logs.map<PeriodRange>((l) => PeriodRange(start: l.periodStart, end: l.periodEnd)).toList();
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                CycleCalendarGrid(
                  month: _displayedMonth,
                  loggedPeriods: periods,
                  prediction: prediction,
                  selectedDate: _selectedDate,
                  daysWithEntries: symptomsAsync.maybeWhen(data: (s) => s.map((e) => e.date).toSet(), orElse: () => {}),
                  onPreviousMonth: () => setState(() => _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month - 1)),
                  onNextMonth: () => setState(() => _displayedMonth = DateTime(_displayedMonth.year, _displayedMonth.month + 1)),
                  onDayTap: (day) => setState(() => _selectedDate = day),
                ),
                if (_selectedDate != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _SelectedDateSummary(date: _selectedDate!, loggedPeriods: periods, prediction: prediction),
                ],
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, s) => Text(l10n.commonCouldNotLoad),
        ),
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

class _SelectedDateSummary extends ConsumerWidget {
  const _SelectedDateSummary({required this.date, required this.loggedPeriods, required this.prediction});
  final DateTime date;
  final List<PeriodRange> loggedPeriods;
  final CyclePrediction prediction;

  String _categoryLabel(AppLocalizations l10n, CycleDayCategory category) {
    switch (category) {
      case CycleDayCategory.period:
        return l10n.cycleLegendPeriod;
      case CycleDayCategory.predictedPeriod:
        return l10n.cycleLegendPredicted;
      case CycleDayCategory.ovulation:
        return l10n.cycleLegendOvulation;
      case CycleDayCategory.fertile:
        return l10n.cycleLegendFertile;
      case CycleDayCategory.none:
        return l10n.cycleCalendarNoDataForDay;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final category = categorizeCycleDay(date, loggedPeriods: loggedPeriods, prediction: prediction);
    final symptomsAsync = ref.watch(cycleSymptomsForDateProvider(date));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${date.day}/${date.month}/${date.year}', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                TextButton(
                  onPressed: () => context.push('/cycle/day', extra: date),
                  child: Text(l10n.cycleCalendarOpenDetails),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(_categoryLabel(l10n, category)),
            symptomsAsync.when(
              data: (symptoms) => symptoms.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Wrap(
                        spacing: AppSpacing.xs,
                        children: [for (final s in symptoms) Chip(label: Text(s.symptom), visualDensity: VisualDensity.compact)],
                      ),
                    ),
              loading: () => const SizedBox.shrink(),
              error: (e, s) => const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
