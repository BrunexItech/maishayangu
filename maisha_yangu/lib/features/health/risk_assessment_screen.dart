import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/health_providers.dart';
import 'domain/hypertension_risk.dart';

/// Hypertension Risk Assessment input screen (§6). Collects only what the
/// transparent risk-factor model (domain/hypertension_risk.dart) actually
/// uses; everything is optional/skippable except age, since the model
/// marks missing BP/weight/height as "incomplete" rather than failing.
class RiskAssessmentScreen extends ConsumerStatefulWidget {
  const RiskAssessmentScreen({super.key});

  @override
  ConsumerState<RiskAssessmentScreen> createState() => _RiskAssessmentScreenState();
}

class _RiskAssessmentScreenState extends ConsumerState<RiskAssessmentScreen> {
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  String _activityLevel = 'moderate';
  bool _smokes = false;
  bool _familyHistory = false;
  bool _diabetes = false;
  bool _kidneyDisease = false;
  bool _highSodium = false;
  String _alcohol = 'none';
  final _sleepController = TextEditingController();
  bool _highStress = false;
  bool _saving = false;

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _sleepController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final age = int.tryParse(_ageController.text);
    if (age == null || age <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.commonInvalidInput)));
      return;
    }
    setState(() => _saving = true);

    final bpMeasurements = await ref.read(healthRepositoryProvider).listMeasurements(type: 'bp');
    String? recentBand;
    if (bpMeasurements.isNotEmpty) {
      final latest = [...bpMeasurements]..sort((a, b) => b.measuredAt.compareTo(a.measuredAt));
      final systolic = (latest.first.valueJson['systolic'] as num).toInt();
      final diastolic = (latest.first.valueJson['diastolic'] as num).toInt();
      recentBand = systolic >= 140 || diastolic >= 90
          ? 'high'
          : systolic >= 120 || diastolic >= 80
              ? 'raised'
              : 'typical';
    }

    final inputs = RiskFactorInputs(
      ageYears: age,
      recentBpBand: recentBand,
      heightCm: double.tryParse(_heightController.text),
      weightKg: double.tryParse(_weightController.text),
      activityLevel: _activityLevel,
      smokes: _smokes,
      familyHistoryHypertension: _familyHistory,
      existingConditions: [if (_diabetes) 'diabetes', if (_kidneyDisease) 'kidney_disease'],
      highSodiumDiet: _highSodium,
      alcoholFrequency: _alcohol,
      sleepHoursTypical: double.tryParse(_sleepController.text),
      highStress: _highStress,
    );
    final result = assessHypertensionRisk(inputs);

    if (_heightController.text.trim().isNotEmpty) {
      await ref.read(healthLocalRepositoryProvider).savePreferences(heightCm: inputs.heightCm);
    }
    final id = await ref.read(healthLocalRepositoryProvider).saveRiskAssessment(inputs, result);
    invalidateAllHealthData(ref);

    if (!mounted) return;
    setState(() => _saving = false);
    context.push('/health/risk-assessment/results', extra: id);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthRiskTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(color: AppColors.softLavender, borderRadius: BorderRadius.circular(AppRadius.card)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.healthRiskIntro, style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(l10n.healthRiskConsentNotice, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(controller: _ageController, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.healthRiskAge)),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(child: TextField(controller: _heightController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l10n.healthRiskHeight))),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: TextField(controller: _weightController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l10n.healthRiskWeight))),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.healthRiskActivityLevel, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              ChoiceChip(label: Text(l10n.healthRiskActivitySedentary), selected: _activityLevel == 'sedentary', onSelected: (_) => setState(() => _activityLevel = 'sedentary')),
              ChoiceChip(label: Text(l10n.healthRiskActivityLight), selected: _activityLevel == 'light', onSelected: (_) => setState(() => _activityLevel = 'light')),
              ChoiceChip(label: Text(l10n.healthRiskActivityModerate), selected: _activityLevel == 'moderate', onSelected: (_) => setState(() => _activityLevel = 'moderate')),
              ChoiceChip(label: Text(l10n.healthRiskActivityActive), selected: _activityLevel == 'active', onSelected: (_) => setState(() => _activityLevel = 'active')),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SwitchListTile(title: Text(l10n.healthRiskSmokes), value: _smokes, onChanged: (v) => setState(() => _smokes = v), contentPadding: EdgeInsets.zero),
          SwitchListTile(title: Text(l10n.healthRiskFamilyHistory), value: _familyHistory, onChanged: (v) => setState(() => _familyHistory = v), contentPadding: EdgeInsets.zero),
          Text(l10n.healthRiskConditions, style: Theme.of(context).textTheme.labelLarge),
          CheckboxListTile(title: Text(l10n.healthRiskConditionDiabetes), value: _diabetes, onChanged: (v) => setState(() => _diabetes = v ?? false), contentPadding: EdgeInsets.zero),
          CheckboxListTile(title: Text(l10n.healthRiskConditionKidney), value: _kidneyDisease, onChanged: (v) => setState(() => _kidneyDisease = v ?? false), contentPadding: EdgeInsets.zero),
          SwitchListTile(title: Text(l10n.healthRiskSodiumDiet), value: _highSodium, onChanged: (v) => setState(() => _highSodium = v), contentPadding: EdgeInsets.zero),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.healthRiskAlcohol, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              ChoiceChip(label: Text(l10n.healthRiskAlcoholNone), selected: _alcohol == 'none', onSelected: (_) => setState(() => _alcohol = 'none')),
              ChoiceChip(label: Text(l10n.healthRiskAlcoholOccasional), selected: _alcohol == 'occasional', onSelected: (_) => setState(() => _alcohol = 'occasional')),
              ChoiceChip(label: Text(l10n.healthRiskAlcoholFrequent), selected: _alcohol == 'frequent', onSelected: (_) => setState(() => _alcohol = 'frequent')),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(controller: _sleepController, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: l10n.healthRiskSleepHours)),
          SwitchListTile(title: Text(l10n.healthRiskStress), value: _highStress, onChanged: (v) => setState(() => _highStress = v), contentPadding: EdgeInsets.zero),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l10n.healthRiskSubmit),
          ),
          const SizedBox(height: AppSpacing.md),
          TextButton(onPressed: () => context.push('/health/risk-assessment/history'), child: Text(l10n.healthRiskHistoryTitle)),
        ],
      ),
    );
  }
}
