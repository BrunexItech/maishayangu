import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../core/notifications/notification_providers.dart';
import 'data/fitness_providers.dart';

/// Fitness Reminders (§13) — same discreet daily-reminder pattern as
/// Health/Cycle reminders, reusing the shared NotificationScheduler.
class FitnessRemindersScreen extends ConsumerStatefulWidget {
  const FitnessRemindersScreen({super.key});

  @override
  ConsumerState<FitnessRemindersScreen> createState() => _FitnessRemindersScreenState();
}

class _FitnessRemindersScreenState extends ConsumerState<FitnessRemindersScreen> {
  bool _enabled = false;
  TimeOfDay _time = const TimeOfDay(hour: 7, minute: 0);
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = await ref.read(fitnessRepositoryProvider).getProfile();
    final json = jsonDecode(profile.reminderPreferencesJson) as Map<String, dynamic>;
    if (!mounted) return;
    setState(() {
      _enabled = json['enabled'] as bool? ?? false;
      _time = TimeOfDay(hour: json['hour'] as int? ?? 7, minute: json['minute'] as int? ?? 0);
      _loaded = true;
    });
  }

  Future<void> _persist() {
    return ref.read(fitnessRepositoryProvider).saveProfile(
          reminderPreferencesJson: jsonEncode({'enabled': _enabled, 'hour': _time.hour, 'minute': _time.minute}),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_loaded) {
      return Scaffold(appBar: AppBar(title: Text(l10n.fitnessRemindersTitle)), body: const Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.fitnessRemindersTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          SwitchListTile(
            title: Text(l10n.fitnessRemindersWorkout),
            subtitle: Text(l10n.fitnessRemindersWorkoutDesc),
            value: _enabled,
            onChanged: (v) async {
              setState(() => _enabled = v);
              await _persist();
              final scheduler = ref.read(notificationSchedulerProvider);
              if (v) {
                await scheduler.requestPermission();
                await scheduler.scheduleFitnessDailyReminder(id: 'workout_reminder', hour: _time.hour, minute: _time.minute);
              } else {
                await scheduler.cancelFitnessDailyReminder('workout_reminder');
              }
            },
          ),
          ListTile(
            title: Text(l10n.healthRemindersTime),
            trailing: Text(_time.format(context)),
            onTap: () async {
              final picked = await showTimePicker(context: context, initialTime: _time);
              if (picked != null) {
                setState(() => _time = picked);
                await _persist();
                if (_enabled) {
                  await ref.read(notificationSchedulerProvider).scheduleFitnessDailyReminder(id: 'workout_reminder', hour: _time.hour, minute: _time.minute);
                }
              }
            },
          ),
        ],
      ),
    );
  }
}
