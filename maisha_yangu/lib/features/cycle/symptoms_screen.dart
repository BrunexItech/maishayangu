import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/cycle_providers.dart';
import 'widgets/symptom_chip.dart';

/// §8 Symptoms & Body Signals — categorized, interactive, multi-select chips
/// (never a plain unformatted list), with optional intensity and notes.
class SymptomsScreen extends ConsumerStatefulWidget {
  SymptomsScreen({super.key, DateTime? date}) : date = date ?? _today;

  final DateTime date;
  static DateTime get _today => DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  @override
  ConsumerState<SymptomsScreen> createState() => _SymptomsScreenState();
}

class _SymptomsScreenState extends ConsumerState<SymptomsScreen> {
  late DateTime _date;
  final Set<String> _physical = {};
  final Set<String> _emotional = {};
  final Set<String> _other = {};
  String _intensity = 'moderate';
  final _notesController = TextEditingController();
  bool _isSaving = false;

  static const _physicalKeys = ['cramps', 'headache', 'backPain', 'breastTenderness', 'bloating', 'fatigue', 'acne', 'nausea', 'appetiteChanges'];
  static const _emotionalKeys = ['irritability', 'anxiety', 'sadness', 'moodChanges', 'emotionalSensitivity', 'calm'];
  static const _otherKeys = ['cervicalMucus', 'dischargeChanges', 'libidoChanges'];

  @override
  void initState() {
    super.initState();
    _date = widget.date;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(now.year - 3), lastDate: now);
    if (picked != null) setState(() => _date = picked);
  }

  IconData _iconFor(String key) {
    switch (key) {
      case 'cramps':
        return Icons.bolt_outlined;
      case 'headache':
        return Icons.psychology_alt_outlined;
      case 'backPain':
        return Icons.accessibility_new_outlined;
      case 'breastTenderness':
        return Icons.favorite_border;
      case 'bloating':
        return Icons.compress_outlined;
      case 'fatigue':
        return Icons.battery_2_bar_outlined;
      case 'acne':
        return Icons.face_retouching_natural_outlined;
      case 'nausea':
        return Icons.sick_outlined;
      case 'appetiteChanges':
        return Icons.restaurant_outlined;
      case 'irritability':
        return Icons.mood_bad_outlined;
      case 'anxiety':
        return Icons.psychology_outlined;
      case 'sadness':
        return Icons.sentiment_dissatisfied_outlined;
      case 'moodChanges':
        return Icons.swap_horiz;
      case 'emotionalSensitivity':
        return Icons.favorite_outline;
      case 'calm':
        return Icons.self_improvement_outlined;
      case 'cervicalMucus':
        return Icons.opacity_outlined;
      case 'dischargeChanges':
        return Icons.water_drop_outlined;
      default:
        return Icons.favorite_outline;
    }
  }

  String _labelFor(AppLocalizations l10n, String key) {
    switch (key) {
      case 'cramps':
        return l10n.cycleSymptomCramps;
      case 'headache':
        return l10n.cycleSymptomHeadache;
      case 'backPain':
        return l10n.symptomBackPain;
      case 'breastTenderness':
        return l10n.cycleSymptomBreastTenderness;
      case 'bloating':
        return l10n.cycleSymptomBloating;
      case 'fatigue':
        return l10n.cycleSymptomFatigue;
      case 'acne':
        return l10n.cycleSymptomAcne;
      case 'nausea':
        return l10n.symptomNausea;
      case 'appetiteChanges':
        return l10n.symptomAppetiteChanges;
      case 'irritability':
        return l10n.symptomIrritability;
      case 'anxiety':
        return l10n.symptomAnxiety;
      case 'sadness':
        return l10n.symptomSadness;
      case 'moodChanges':
        return l10n.cycleSymptomMoodSwings;
      case 'emotionalSensitivity':
        return l10n.symptomEmotionalSensitivity;
      case 'calm':
        return l10n.symptomFeelingCalm;
      case 'cervicalMucus':
        return l10n.symptomCervicalMucus;
      case 'dischargeChanges':
        return l10n.symptomDischargeChanges;
      default:
        return l10n.symptomLibidoChanges;
    }
  }

  Future<void> _save() async {
    final all = {..._physical, ..._emotional, ..._other};
    if (all.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _isSaving = true);
    try {
      final repo = ref.read(cycleRepositoryProvider);
      final notes = _notesController.text.trim().isEmpty ? null : _notesController.text.trim();
      for (final key in _physical) {
        await repo.addSymptomRecord(date: _date, symptom: key, category: 'physical', severity: _intensity, notes: notes);
      }
      for (final key in _emotional) {
        await repo.addSymptomRecord(date: _date, symptom: key, category: 'emotional', severity: _intensity, notes: notes);
      }
      for (final key in _other) {
        await repo.addSymptomRecord(date: _date, symptom: key, category: 'other', severity: _intensity, notes: notes);
      }
      ref.invalidate(cycleSymptomsForDateProvider(_date));
      invalidateAllCycleData(ref);
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.cycleSymptomAdded)));
      Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.symptomsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.calendar_today_outlined), label: Text('${_date.day}/${_date.month}/${_date.year}')),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.symptomsPhysical, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final key in _physicalKeys)
                SymptomChip(
                  icon: _iconFor(key),
                  label: _labelFor(l10n, key),
                  selected: _physical.contains(key),
                  onTap: () => setState(() => _physical.contains(key) ? _physical.remove(key) : _physical.add(key)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.symptomsEmotional, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final key in _emotionalKeys)
                SymptomChip(
                  icon: _iconFor(key),
                  label: _labelFor(l10n, key),
                  selected: _emotional.contains(key),
                  onTap: () => setState(() => _emotional.contains(key) ? _emotional.remove(key) : _emotional.add(key)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.symptomsOtherSignals, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final key in _otherKeys)
                SymptomChip(
                  icon: _iconFor(key),
                  label: _labelFor(l10n, key),
                  selected: _other.contains(key),
                  onTap: () => setState(() => _other.contains(key) ? _other.remove(key) : _other.add(key)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.cycleSelectSeverity, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'mild', label: Text(l10n.cycleSeverityMild)),
              ButtonSegment(value: 'moderate', label: Text(l10n.cycleSeverityModerate)),
              ButtonSegment(value: 'severe', label: Text(l10n.cycleSeveritySevere)),
            ],
            selected: {_intensity},
            onSelectionChanged: (s) => setState(() => _intensity = s.first),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.logPeriodNotes, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          TextField(controller: _notesController, maxLines: 3, decoration: InputDecoration(hintText: l10n.logPeriodNotesHint, border: const OutlineInputBorder())),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppTouchTarget.minimum)),
            onPressed: _isSaving ? null : _save,
            icon: _isSaving ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save_outlined),
            label: Text(l10n.cycleSaveEntry, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
