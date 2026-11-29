import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/cycle_providers.dart';
import 'domain/cycle_prediction.dart';

/// §5 Log Period — also doubles as the §11/§14 edit screen for an existing
/// record when [existingLogId] is given (Cycle History → Cycle Entry
/// Details → Edit routes here with the record's current values prefilled).
class LogPeriodScreen extends ConsumerStatefulWidget {
  const LogPeriodScreen({
    super.key,
    this.existingLogId,
    this.existingStart,
    this.existingEnd,
    this.existingNotes,
  });

  final String? existingLogId;
  final DateTime? existingStart;
  final DateTime? existingEnd;
  final String? existingNotes;

  @override
  ConsumerState<LogPeriodScreen> createState() => _LogPeriodScreenState();
}

class _LogPeriodScreenState extends ConsumerState<LogPeriodScreen> {
  DateTime? _start;
  bool _ongoing = true;
  DateTime? _end;
  String? _flowIntensity;
  final _notesController = TextEditingController();
  bool _isSaving = false;

  bool get _isEditing => widget.existingLogId != null;

  @override
  void initState() {
    super.initState();
    _start = widget.existingStart;
    _end = widget.existingEnd;
    _ongoing = widget.existingEnd == null;
    _notesController.text = widget.existingNotes ?? '';
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _start ?? now,
      firstDate: DateTime(now.year - 3),
      lastDate: now, // §5.2: no unreasonable future dates
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _pickEnd() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _end ?? _start ?? now,
      firstDate: _start ?? DateTime(now.year - 3),
      lastDate: now,
    );
    if (picked != null) setState(() => _end = picked);
  }

  Future<bool> _confirmOverlap(BuildContext context, PeriodRange overlapping) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.logPeriodOverlapTitle),
        content: Text(l10n.logPeriodOverlapBody('${overlapping.start.day}/${overlapping.start.month}/${overlapping.start.year}')),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.logPeriodSaveAnyway)),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_start == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.logPeriodStartRequired)));
      return;
    }
    if (!_ongoing && _end == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.logPeriodEndRequired)));
      return;
    }
    if (_end != null && _end!.isBefore(_start!)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.logPeriodEndBeforeStart)));
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(cycleRepositoryProvider);
      final existingPeriods = await repo.listPeriodRanges();
      final overlap = findOverlappingPeriod(_start!, _ongoing ? null : _end, existingPeriods);
      if (overlap != null) {
        if (!mounted) return;
        final proceed = await _confirmOverlap(context, overlap);
        if (!proceed) {
          setState(() => _isSaving = false);
          return;
        }
      }

      final notes = _notesController.text.trim().isEmpty ? null : _notesController.text.trim();
      final String cycleLogId;
      if (_isEditing) {
        cycleLogId = widget.existingLogId!;
        await repo.updatePeriod(cycleLogId, start: _start, end: _ongoing ? null : _end, clearEnd: _ongoing, notes: notes);
      } else {
        cycleLogId = await repo.logPeriod(start: _start!, end: _ongoing ? null : _end, notes: notes);
      }

      if (_flowIntensity != null) {
        final end = _ongoing ? _start! : _end!;
        for (var day = _start!; !day.isAfter(end); day = day.add(const Duration(days: 1))) {
          await repo.setDailyFlow(cycleLogId, day, _flowIntensity!);
        }
      }

      invalidateAllCycleData(ref);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.logPeriodSaved)));
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.logPeriodTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(l10n.logPeriodWhenStarted, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _pickStart,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(_start == null ? l10n.logPeriodSelectDate : '${_start!.day}/${_start!.month}/${_start!.year}'),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.logPeriodStillOngoing, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: true, label: Text(l10n.logPeriodYesOngoing)),
              ButtonSegment(value: false, label: Text(l10n.logPeriodNoEnded)),
            ],
            selected: {_ongoing},
            onSelectionChanged: (s) => setState(() => _ongoing = s.first),
          ),
          if (!_ongoing) ...[
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: _pickEnd,
              icon: const Icon(Icons.event_outlined),
              label: Text(_end == null ? l10n.logPeriodSelectEndDate : '${_end!.day}/${_end!.month}/${_end!.year}'),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.logPeriodFlowIntensity, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final level in ['light', 'medium', 'heavy', 'very_heavy'])
                ChoiceChip(
                  label: Text(_flowLabel(l10n, level)),
                  selected: _flowIntensity == level,
                  onSelected: (_) => setState(() => _flowIntensity = _flowIntensity == level ? null : level),
                  selectedColor: colorScheme.primary,
                  labelStyle: TextStyle(color: _flowIntensity == level ? Colors.white : null),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.logPeriodNotes, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: InputDecoration(hintText: l10n.logPeriodNotesHint, border: const OutlineInputBorder()),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppTouchTarget.minimum)),
            onPressed: _isSaving ? null : _save,
            icon: _isSaving
                ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.save_outlined),
            label: Text(l10n.logPeriodSave, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  String _flowLabel(AppLocalizations l10n, String level) {
    switch (level) {
      case 'light':
        return l10n.logPeriodFlowLight;
      case 'medium':
        return l10n.logPeriodFlowMedium;
      case 'heavy':
        return l10n.logPeriodFlowHeavy;
      default:
        return l10n.logPeriodFlowVeryHeavy;
    }
  }
}
