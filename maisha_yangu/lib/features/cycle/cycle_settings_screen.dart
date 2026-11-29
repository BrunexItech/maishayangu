import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/state/app_preferences.dart';
import '../../core/notifications/cycle_notification_scheduler.dart';
import 'data/cycle_providers.dart';

/// §12 Cycle Settings — optional typical-length overrides (§12.2) and
/// reminder toggles (§12.3), never forcing a value the user doesn't know.
class CycleSettingsScreen extends ConsumerStatefulWidget {
  const CycleSettingsScreen({super.key});

  @override
  ConsumerState<CycleSettingsScreen> createState() => _CycleSettingsScreenState();
}

class _CycleSettingsScreenState extends ConsumerState<CycleSettingsScreen> {
  int? _cycleLength;
  int? _periodDuration;
  bool _periodReminder = false;
  bool _fertileWindowReminder = false;
  bool _dailyCheckInReminder = false;
  bool _loaded = false;

  Future<void> _load() async {
    final prefs = await ref.read(cycleRepositoryProvider).getPreferences();
    final reminderPrefs = jsonDecode(prefs.reminderPreferencesJson) as Map<String, dynamic>;
    if (!mounted) return;
    setState(() {
      _cycleLength = prefs.typicalCycleLengthDays;
      _periodDuration = prefs.typicalPeriodDurationDays;
      _periodReminder = reminderPrefs['periodReminder'] as bool? ?? false;
      _fertileWindowReminder = reminderPrefs['fertileWindowReminder'] as bool? ?? false;
      _dailyCheckInReminder = reminderPrefs['dailyCheckInReminder'] as bool? ?? false;
      _loaded = true;
    });
  }

  Future<void> _save() async {
    final reminderPrefs = jsonEncode({
      'periodReminder': _periodReminder,
      'fertileWindowReminder': _fertileWindowReminder,
      'dailyCheckInReminder': _dailyCheckInReminder,
    });
    await ref.read(cycleRepositoryProvider).savePreferences(
          typicalCycleLengthDays: _cycleLength,
          typicalPeriodDurationDays: _periodDuration,
          reminderPreferencesJson: reminderPrefs,
        );
    ref.invalidate(cyclePreferencesProvider);
    ref.invalidate(cyclePhaseInfoProvider);
    await ref.read(cycleNotificationSchedulerProvider).rescheduleFromPreferences(ref);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.commonSaved)));
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final discreet = ref.watch(discreetModeProvider);

    if (!_loaded) {
      return Scaffold(appBar: AppBar(title: Text(l10n.cycleSettingsTitle)), body: const Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.cycleSettingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(l10n.settingsTypicalLengths, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          _NumberField(
            label: l10n.settingsTypicalCycleLength,
            value: _cycleLength,
            onChanged: (v) => setState(() => _cycleLength = v),
          ),
          const SizedBox(height: AppSpacing.sm),
          _NumberField(
            label: l10n.settingsTypicalPeriodDuration,
            value: _periodDuration,
            onChanged: (v) => setState(() => _periodDuration = v),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.settingsReminders, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsPeriodReminder),
            value: _periodReminder,
            onChanged: (v) => setState(() => _periodReminder = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsFertileWindowReminder),
            value: _fertileWindowReminder,
            onChanged: (v) => setState(() => _fertileWindowReminder = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsDailyCheckInReminder),
            value: _dailyCheckInReminder,
            onChanged: (v) => setState(() => _dailyCheckInReminder = v),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.settingsPrivacy, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.cycleDiscreetTitle),
            subtitle: Text(l10n.settingsDiscreetModeBody),
            value: discreet,
            onChanged: (v) => ref.read(discreetModeProvider.notifier).state = v,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.delete_forever_outlined, color: AppColors.statusNegative),
            title: Text(l10n.cycleDeleteAllData, style: const TextStyle(color: AppColors.statusNegative)),
            onTap: () => _confirmDeleteAll(context),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(onPressed: _save, style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppTouchTarget.minimum)), child: Text(l10n.commonSave)),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAll(BuildContext context) async {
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
    invalidateAllCycleData(ref);
    await ref.read(cycleNotificationSchedulerProvider).cancelAll();
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({required this.label, required this.value, required this.onChanged});
  final String label;
  final int? value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: value?.toString(),
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      onChanged: (text) => onChanged(int.tryParse(text)),
    );
  }
}
