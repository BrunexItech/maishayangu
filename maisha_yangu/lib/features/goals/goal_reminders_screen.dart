import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../core/notifications/notification_providers.dart';
import 'data/goals_providers.dart';

/// §22 — Goal reminders, scheduled locally (same pattern as Habit reminders)
/// via the existing Android notification architecture. Never claims a
/// reminder is active unless it was actually scheduled.
class GoalRemindersScreen extends ConsumerWidget {
  const GoalRemindersScreen({super.key, required this.goalId, required this.goalTitle});
  final String goalId;
  final String goalTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsRemindersTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _ReminderTile(entityType: 'goal', entityId: goalId, title: goalTitle, subtitle: l10n.goalsReminderGoal),
          _ReminderTile(entityType: 'goal_review', entityId: goalId, title: l10n.goalsReminderReviewTitle, subtitle: l10n.goalsReminderReviewSubtitle),
        ],
      ),
    );
  }
}

class _ReminderTile extends ConsumerStatefulWidget {
  const _ReminderTile({required this.entityType, required this.entityId, required this.title, required this.subtitle});
  final String entityType;
  final String entityId;
  final String title;
  final String subtitle;

  @override
  ConsumerState<_ReminderTile> createState() => _ReminderTileState();
}

class _ReminderTileState extends ConsumerState<_ReminderTile> {
  bool _enabled = false;
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final reminder = await ref.read(goalsLocalRepositoryProvider).getReminder(widget.entityType, widget.entityId);
    if (mounted) {
      setState(() {
        _enabled = reminder?.enabled ?? false;
        if (reminder != null) _time = TimeOfDay(hour: reminder.hour, minute: reminder.minute);
        _loaded = true;
      });
    }
  }

  Future<void> _toggle(bool value) async {
    setState(() => _enabled = value);
    await ref.read(goalsLocalRepositoryProvider).saveReminder(widget.entityType, widget.entityId, enabled: value, hour: _time.hour, minute: _time.minute);
    final scheduler = ref.read(notificationSchedulerProvider);
    if (value) {
      await scheduler.scheduleGoalDailyReminder(id: '${widget.entityType}_${widget.entityId}', hour: _time.hour, minute: _time.minute);
    } else {
      await scheduler.cancelGoalDailyReminder('${widget.entityType}_${widget.entityId}');
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) {
      setState(() => _time = picked);
      if (_enabled) await _toggle(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: SwitchListTile(
        title: Text(widget.title),
        subtitle: Text('${widget.subtitle} · ${_time.format(context)}'),
        value: _enabled,
        onChanged: _toggle,
        secondary: IconButton(icon: const Icon(Icons.access_time), onPressed: _pickTime),
      ),
    );
  }
}
