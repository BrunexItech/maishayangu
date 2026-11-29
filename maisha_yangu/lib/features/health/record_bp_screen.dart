import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/measurement_result_dialog.dart';
import 'data/health_providers.dart';

/// Full Record Blood Pressure screen (§5): systolic, diastolic, optional
/// pulse (cached locally — the backend has no pulse field yet, see
/// HealthRepository's doc comment), date, time, context/location, and
/// notes. Validated before submit. Links out to measurement-technique
/// guidance so it's always one tap away while recording.
class RecordBpScreen extends ConsumerStatefulWidget {
  const RecordBpScreen({super.key});

  @override
  ConsumerState<RecordBpScreen> createState() => _RecordBpScreenState();
}

class _RecordBpScreenState extends ConsumerState<RecordBpScreen> {
  final _systolicController = TextEditingController();
  final _diastolicController = TextEditingController();
  final _pulseController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _date = DateTime.now();
  TimeOfDay _time = TimeOfDay.now();
  String _context = 'home';
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _systolicController.dispose();
    _diastolicController.dispose();
    _pulseController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final systolic = int.tryParse(_systolicController.text);
    final diastolic = int.tryParse(_diastolicController.text);
    if (systolic == null || diastolic == null || systolic <= 0 || diastolic <= 0) {
      setState(() => _error = l10n.commonInvalidInput);
      return;
    }
    final pulseText = _pulseController.text.trim();
    final pulse = pulseText.isEmpty ? null : int.tryParse(pulseText);
    if (pulseText.isNotEmpty && pulse == null) {
      setState(() => _error = l10n.commonInvalidInput);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final measuredAt = DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);
    try {
      final result = await ref.read(healthRepositoryProvider).recordBp(
            systolic: systolic,
            diastolic: diastolic,
            measuredAt: measuredAt,
            position: _context,
            notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
          );
      if (pulse != null) {
        await ref.read(healthLocalRepositoryProvider).cachePulse(result.measurement.id, pulse);
      }
      invalidateAllHealthData(ref);
      if (!mounted) return;
      await showMeasurementResult(context, classification: result.classification, trendFlag: result.trendFlag);
      if (!mounted) return;
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = l10n.healthCouldNotLoad;
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.healthBpRecordTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: l10n.healthBpTechniqueGuidance,
            onPressed: () => _showTechniqueGuidance(context, l10n),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _systolicController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.healthSystolic),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextField(
                  controller: _diastolicController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.healthDiastolic),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _pulseController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.healthBpPulseOptional, suffixText: l10n.healthBpPulseUnit),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.healthBpContextLabel, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              ChoiceChip(label: Text(l10n.healthBpContextHome), selected: _context == 'home', onSelected: (_) => setState(() => _context = 'home')),
              ChoiceChip(label: Text(l10n.healthBpContextClinic), selected: _context == 'clinic', onSelected: (_) => setState(() => _context = 'clinic')),
              ChoiceChip(label: Text(l10n.healthBpContextPharmacy), selected: _context == 'pharmacy', onSelected: (_) => setState(() => _context = 'pharmacy')),
              ChoiceChip(label: Text(l10n.healthBpContextOther), selected: _context == 'other', onSelected: (_) => setState(() => _context = 'other')),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2020), lastDate: DateTime.now());
                    if (picked != null) setState(() => _date = picked);
                  },
                  child: Text('${l10n.healthBpDateLabel}: ${_date.day}/${_date.month}/${_date.year}'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final picked = await showTimePicker(context: context, initialTime: _time);
                    if (picked != null) setState(() => _time = picked);
                  },
                  child: Text('${l10n.healthBpTimeLabel}: ${_time.format(context)}'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: InputDecoration(labelText: l10n.healthBpNotesLabel, border: const OutlineInputBorder()),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_error!, style: TextStyle(color: AppColors.statusNegative)),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }

  void _showTechniqueGuidance(BuildContext context, AppLocalizations l10n) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.healthBpTechniqueTitle, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.healthBpTechniqueBody),
          ],
        ),
      ),
    );
  }
}
