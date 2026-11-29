import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../core/notifications/notification_providers.dart';
import 'data/habits_providers.dart';

/// §15 Habit Reminder Management — per-habit and per-routine reminders,
/// reusing the shared NotificationScheduler (same discreet daily-repeat
/// pattern as every other module).
class HabitRemindersScreen extends ConsumerWidget {
  const HabitRemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final habitsAsync = ref.watch(habitsListProvider);
    final routinesAsync = ref.watch(routinesListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.habitRemindersTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(l10n.habitRemindersForHabits, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          habitsAsync.when(
            data: (habits) => habits.isEmpty
                ? Text(l10n.habitsNoneYetLong)
                : Column(children: [for (final h in habits) _ReminderTile(entityType: 'habit', entityId: h.id, label: h.name)]),
            loading: () => const SizedBox.shrink(),
            error: (e, s) => const SizedBox.shrink(),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.habitRemindersForRoutines, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          routinesAsync.when(
            data: (routines) => routines.isEmpty
                ? Text(l10n.habitsNoRoutinesYet)
                : Column(children: [for (final r in routines) _ReminderTile(entityType: 'routine', entityId: r.id, label: r.name)]),
            loading: () => const SizedBox.shrink(),
            error: (e, s) => const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _ReminderTile extends ConsumerStatefulWidget {
  const _ReminderTile({required this.entityType, required this.entityId, required this.label});
  final String entityType;
  final String entityId;
  final String label;

  @override
  ConsumerState<_ReminderTile> createState() => _ReminderTileState();
}

class _ReminderTileState extends ConsumerState<_ReminderTile> {
  bool _enabled = false;
  TimeOfDay _time = const TimeOfDay(hour: 8, minute: 0);
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final reminder = await ref.read(habitsLocalRepositoryProvider).getReminder(widget.entityType, widget.entityId);
    if (!mounted) return;
    setState(() {
      _enabled = reminder?.enabled ?? false;
      _time = TimeOfDay(hour: reminder?.hour ?? 8, minute: reminder?.minute ?? 0);
      _loaded = true;
    });
  }

  Future<void> _persist() async {
    await ref.read(habitsLocalRepositoryProvider).saveReminder(widget.entityType, widget.entityId, enabled: _enabled, hour: _time.hour, minute: _time.minute);
    final scheduler = ref.read(notificationSchedulerProvider);
    final id = '${widget.entityType}_${widget.entityId}';
    if (_enabled) {
      await scheduler.requestPermission();
      await scheduler.scheduleHabitDailyReminder(id: id, hour: _time.hour, minute: _time.minute);
    } else {
      await scheduler.cancelHabitDailyReminder(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_loaded) return const SizedBox.shrink();
    return Card(
      child: ListTile(
        title: Text(widget.label),
        subtitle: _enabled ? Text(_time.format(context)) : Text(l10n.habitRemindersOff),
        trailing: Switch(
          value: _enabled,
          onChanged: (v) async {
            setState(() => _enabled = v);
            await _persist();
          },
        ),
        onTap: () async {
          final picked = await showTimePicker(context: context, initialTime: _time);
          if (picked != null) {
            setState(() => _time = picked);
            await _persist();
          }
        },
      ),
    );
  }
}
