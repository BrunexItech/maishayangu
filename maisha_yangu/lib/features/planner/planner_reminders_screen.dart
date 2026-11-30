import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../core/notifications/notification_providers.dart';
import 'data/planner_providers.dart';

/// §15 Planner reminders for a single task or event — one-off at a specific
/// date/time, scheduled via the existing Android notification architecture.
/// Never claims a reminder is active unless actually scheduled.
class PlannerRemindersScreen extends ConsumerStatefulWidget {
  const PlannerRemindersScreen({super.key, required this.entityType, required this.entityId, required this.title, required this.defaultAt});
  final String entityType; // task|event
  final String entityId;
  final String title;
  final DateTime defaultAt;

  @override
  ConsumerState<PlannerRemindersScreen> createState() => _PlannerRemindersScreenState();
}

class _PlannerRemindersScreenState extends ConsumerState<PlannerRemindersScreen> {
  bool _enabled = false;
  DateTime? _remindAt;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final reminder = await ref.read(plannerLocalRepositoryProvider).getReminder(widget.entityType, widget.entityId);
    if (mounted) {
      setState(() {
        _enabled = reminder?.enabled ?? false;
        _remindAt = reminder?.remindAt ?? widget.defaultAt.subtract(const Duration(hours: 1));
        _loaded = true;
      });
    }
  }

  Future<void> _toggle(bool value) async {
    setState(() => _enabled = value);
    await ref.read(plannerLocalRepositoryProvider).saveReminder(widget.entityType, widget.entityId, enabled: value, remindAt: _remindAt!);
    final scheduler = ref.read(notificationSchedulerProvider);
    final id = '${widget.entityType}_${widget.entityId}';
    if (value) {
      await scheduler.schedulePlannerReminder(id: id, at: _remindAt!);
    } else {
      await scheduler.cancelPlannerReminder(id);
    }
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(context: context, initialDate: _remindAt!, firstDate: DateTime.now(), lastDate: widget.defaultAt);
    if (date == null) return;
    if (!mounted) return;
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_remindAt!));
    if (time == null) return;
    setState(() => _remindAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
    if (_enabled) await _toggle(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!_loaded) return Scaffold(appBar: AppBar(title: Text(l10n.plannerRemindersTitle)), body: const Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.plannerRemindersTitle)),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Card(
          child: Column(
            children: [
              SwitchListTile(title: Text(widget.title), value: _enabled, onChanged: _toggle),
              ListTile(
                leading: const Icon(Icons.access_time),
                title: Text('${_remindAt!.day}/${_remindAt!.month}/${_remindAt!.year} ${_remindAt!.hour.toString().padLeft(2, '0')}:${_remindAt!.minute.toString().padLeft(2, '0')}'),
                onTap: _pickDateTime,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
