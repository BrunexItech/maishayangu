import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../core/notifications/notification_providers.dart';
import 'data/health_providers.dart';

/// Health Reminders / Settings (§11) — BP recording and action-plan
/// reminders, reusing the shared [NotificationScheduler] (same discreet
/// wording as the Cycle module's reminders) rather than a second
/// notification system. Toggles and time persist in HealthPreferencesTable.
class HealthRemindersScreen extends ConsumerStatefulWidget {
  const HealthRemindersScreen({super.key});

  @override
  ConsumerState<HealthRemindersScreen> createState() => _HealthRemindersScreenState();
}

class _HealthRemindersScreenState extends ConsumerState<HealthRemindersScreen> {
  bool _bpReminder = false;
  bool _actionPlanReminder = false;
  TimeOfDay _time = const TimeOfDay(hour: 8, minute: 0);
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await ref.read(healthLocalRepositoryProvider).getPreferences();
    final json = jsonDecode(prefs.reminderPreferencesJson) as Map<String, dynamic>;
    if (!mounted) return;
    setState(() {
      _bpReminder = json['bpReminder'] as bool? ?? false;
      _actionPlanReminder = json['actionPlanReminder'] as bool? ?? false;
      _time = TimeOfDay(hour: json['hour'] as int? ?? 8, minute: json['minute'] as int? ?? 0);
      _loaded = true;
    });
  }

  Future<void> _persistAndSync() async {
    await ref.read(healthLocalRepositoryProvider).savePreferences(
          reminderPreferencesJson: jsonEncode({
            'bpReminder': _bpReminder,
            'actionPlanReminder': _actionPlanReminder,
            'hour': _time.hour,
            'minute': _time.minute,
          }),
        );
    final scheduler = ref.read(notificationSchedulerProvider);
    if (_bpReminder) {
      await scheduler.requestPermission();
      await scheduler.scheduleHealthDailyReminder(id: 'bp_reminder', hour: _time.hour, minute: _time.minute);
    } else {
      await scheduler.cancelHealthDailyReminder('bp_reminder');
    }
    if (_actionPlanReminder) {
      await scheduler.requestPermission();
      await scheduler.scheduleHealthDailyReminder(id: 'action_plan_reminder', hour: _time.hour, minute: _time.minute);
    } else {
      await scheduler.cancelHealthDailyReminder('action_plan_reminder');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_loaded) {
      return Scaffold(appBar: AppBar(title: Text(l10n.healthRemindersTitle)), body: const Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.healthRemindersTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          SwitchListTile(
            title: Text(l10n.healthRemindersBpRecording),
            subtitle: Text(l10n.healthRemindersBpRecordingDesc),
            value: _bpReminder,
            onChanged: (v) async {
              setState(() => _bpReminder = v);
              await _persistAndSync();
            },
          ),
          SwitchListTile(
            title: Text(l10n.healthActionPlanTitle),
            subtitle: Text(l10n.healthRemindersActionPlanDesc),
            value: _actionPlanReminder,
            onChanged: (v) async {
              setState(() => _actionPlanReminder = v);
              await _persistAndSync();
            },
          ),
          const SizedBox(height: AppSpacing.md),
          ListTile(
            title: Text(l10n.healthRemindersTime),
            trailing: Text(_time.format(context)),
            onTap: () async {
              final picked = await showTimePicker(context: context, initialTime: _time);
              if (picked != null) {
                setState(() => _time = picked);
                await _persistAndSync();
              }
            },
          ),
        ],
      ),
    );
  }
}
