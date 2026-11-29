import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/cycle_providers.dart';
import 'domain/cycle_prediction.dart';
import 'widgets/cycle_phase_colors.dart';

const _moodKeys = ['great', 'good', 'okay', 'low', 'unwell'];

/// §7 Daily Cycle Details — one date's full picture plus a quick optional
/// check-in, replacing the previous "check-in" screen that only ever
/// covered today. Mood/notes are now stored through the proper
/// `CycleCheckIns` table (§16.4) instead of being piggybacked onto
/// `CycleSymptoms` as a `mood_<key>` tag.
class CycleDailyDetailsScreen extends ConsumerStatefulWidget {
  CycleDailyDetailsScreen({super.key, DateTime? date}) : date = date ?? _today;

  final DateTime date;
  static DateTime get _today => DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  @override
  ConsumerState<CycleDailyDetailsScreen> createState() => _CycleDailyDetailsScreenState();
}

class _CycleDailyDetailsScreenState extends ConsumerState<CycleDailyDetailsScreen> {
  String? _selectedMood;
  bool _loadedExistingMood = false;
  bool _isSaving = false;

  Color _moodColor(ColorScheme colorScheme, String key) {
    switch (key) {
      case 'great':
        return AppColors.statusPositive;
      case 'good':
        return colorScheme.secondary;
      case 'okay':
        return AppColors.statusWarning;
      case 'low':
        return colorScheme.primary;
      default:
        return AppColors.statusNegative;
    }
  }

  IconData _moodIcon(String key) {
    switch (key) {
      case 'great':
        return Icons.sentiment_very_satisfied;
      case 'good':
        return Icons.sentiment_satisfied;
      case 'okay':
        return Icons.sentiment_neutral;
      case 'low':
        return Icons.sentiment_dissatisfied;
      default:
        return Icons.sentiment_very_dissatisfied;
    }
  }

  String _moodLabel(AppLocalizations l10n, String key) {
    switch (key) {
      case 'great':
        return l10n.cycleMoodGreat;
      case 'good':
        return l10n.cycleMoodGood;
      case 'okay':
        return l10n.cycleMoodOkay;
      case 'low':
        return l10n.cycleMoodLow;
      default:
        return l10n.cycleMoodUnwell;
    }
  }

  Future<void> _logPeriodStarted() async {
    await ref.read(cycleRepositoryProvider).logPeriod(start: widget.date);
    invalidateAllCycleData(ref);
  }

  Future<void> _logPeriodEnded() async {
    final logs = await ref.read(cycleRepositoryProvider).listCycleLogs();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final openLog = logs.where((l) => l.periodEnd == null).firstOrNull;
    if (openLog == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.cycleNoOpenPeriodToEnd)));
      return;
    }
    await ref.read(cycleRepositoryProvider).logPeriodEnd(openLog.id, widget.date);
    invalidateAllCycleData(ref);
  }

  Future<void> _saveMood() async {
    if (_selectedMood == null) return;
    setState(() => _isSaving = true);
    try {
      await ref.read(cycleRepositoryProvider).setCheckInForDate(widget.date, mood: _selectedMood);
      ref.invalidate(cycleCheckInForDateProvider(widget.date));
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.cycleEntrySaved)));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final logsAsync = ref.watch(cycleLogsProvider);
    final predictionAsync = ref.watch(cyclePredictionProvider);
    final checkInAsync = ref.watch(cycleCheckInForDateProvider(widget.date));
    final symptomsAsync = ref.watch(cycleSymptomsForDateProvider(widget.date));

    checkInAsync.whenData((checkIn) {
      if (!_loadedExistingMood && checkIn?.mood != null) {
        _loadedExistingMood = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _selectedMood = checkIn!.mood);
        });
      }
    });

    return Scaffold(
      appBar: AppBar(title: Text('${widget.date.day}/${widget.date.month}/${widget.date.year}')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          logsAsync.when(
            data: (logs) => predictionAsync.when(
              data: (prediction) {
                final periods = logs.map<PeriodRange>((l) => PeriodRange(start: l.periodStart, end: l.periodEnd)).toList();
                final phaseInfo = computeCyclePhaseInfo(today: widget.date, loggedPeriods: periods, prediction: prediction);
                final category = categorizeCycleDay(widget.date, loggedPeriods: periods, prediction: prediction);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (phaseInfo != null) ...[
                          Row(
                            children: [
                              Icon(Icons.circle, size: 12, color: colorForCyclePhase(phaseInfo.phase)),
                              const SizedBox(width: AppSpacing.xs),
                              Text(l10n.cycleWheelCycleDay, style: Theme.of(context).textTheme.labelMedium),
                              const Spacer(),
                              Text('${phaseInfo.cycleDay}', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(labelForCyclePhase(phaseInfo.phase, l10n), style: TextStyle(color: colorForCyclePhase(phaseInfo.phase), fontWeight: FontWeight.bold)),
                        ] else
                          Text(l10n.cycleWheelNoDataYet),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          category == CycleDayCategory.period
                              ? l10n.dailyDetailsPeriodDay
                              : category == CycleDayCategory.predictedPeriod
                                  ? l10n.dailyDetailsPredictedPeriodDay
                                  : l10n.dailyDetailsNoPeriodRecorded,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => Text(l10n.commonCouldNotLoad),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, s) => Text(l10n.commonCouldNotLoad),
          ),
          const SizedBox(height: AppSpacing.md),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.cycleHowAreYouFeeling, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      for (final key in _moodKeys)
                        _MoodOption(
                          icon: _moodIcon(key),
                          label: _moodLabel(l10n, key),
                          color: _moodColor(colorScheme, key),
                          selected: _selectedMood == key,
                          onTap: () {
                            setState(() => _selectedMood = key);
                            _saveMood();
                          },
                        ),
                    ],
                  ),
                  if (_isSaving) ...[
                    const SizedBox(height: AppSpacing.sm),
                    const LinearProgressIndicator(),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.cyclePeriodStatus, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(onPressed: _logPeriodStarted, icon: const Icon(Icons.water_drop), label: Text(l10n.cyclePeriodStarted)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(onPressed: _logPeriodEnded, icon: const Icon(Icons.water_drop_outlined), label: Text(l10n.cyclePeriodEnded)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.dailyDetailsSymptomsToday, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          symptomsAsync.when(
            data: (symptoms) => symptoms.isEmpty
                ? Text(l10n.dailyDetailsNoSymptomsYet, style: Theme.of(context).textTheme.bodySmall)
                : Wrap(spacing: AppSpacing.xs, children: [for (final s in symptoms) Chip(label: Text(s.symptom))]),
            loading: () => const LinearProgressIndicator(),
            error: (e, s) => Text(l10n.commonCouldNotLoad),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: () => context.push('/cycle/symptoms', extra: widget.date),
            icon: const Icon(Icons.add),
            label: Text(l10n.dailyDetailsLogSymptoms),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            onPressed: () => context.push('/cycle/calendar'),
            icon: const Icon(Icons.calendar_month_outlined),
            label: Text(l10n.cycleCalendarTitle),
          ),
        ],
      ),
    );
  }
}

class _MoodOption extends StatelessWidget {
  const _MoodOption({required this.icon, required this.label, required this.color, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 26, backgroundColor: selected ? color : color.withValues(alpha: 0.15), child: Icon(icon, color: selected ? Colors.white : color)),
          const SizedBox(height: AppSpacing.xs),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}
