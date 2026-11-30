import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/planner_providers.dart';
import 'domain/planner_enums.dart';

/// §12 — Create Event: title, date/time, location, category, notes.
class CreateEditEventScreen extends ConsumerStatefulWidget {
  const CreateEditEventScreen({super.key});

  @override
  ConsumerState<CreateEditEventScreen> createState() => _CreateEditEventScreenState();
}

class _CreateEditEventScreenState extends ConsumerState<CreateEditEventScreen> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();
  String? _category;
  DateTime _date = DateTime.now();
  TimeOfDay _startTime = TimeOfDay.now();
  TimeOfDay? _endTime;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 3650)));
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(context: context, initialTime: _startTime);
    if (picked != null) setState(() => _startTime = picked);
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(context: context, initialTime: _endTime ?? _startTime);
    if (picked != null) setState(() => _endTime = picked);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_titleController.text.trim().isEmpty) {
      setState(() => _errorMessage = l10n.plannerTitleRequired);
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final startsAt = DateTime(_date.year, _date.month, _date.day, _startTime.hour, _startTime.minute);
      final endsAt = _endTime != null ? DateTime(_date.year, _date.month, _date.day, _endTime!.hour, _endTime!.minute) : null;
      await ref.read(plannerRepositoryProvider).createEvent(
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
            startsAt: startsAt,
            endsAt: endsAt,
            location: _locationController.text.trim().isEmpty ? null : _locationController.text.trim(),
            category: _category,
            notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
          );
      invalidateAllPlannerData(ref);
      if (!mounted) return;
      context.pop();
    } catch (e) {
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.plannerNewEvent)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(controller: _titleController, decoration: InputDecoration(labelText: l10n.plannerTitleField)),
            const SizedBox(height: AppSpacing.md),
            TextField(controller: _descriptionController, maxLines: 2, decoration: InputDecoration(labelText: l10n.goalsDescriptionField)),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(onPressed: _pickDate, icon: const Icon(Icons.event_outlined), label: Text('${_date.day}/${_date.month}/${_date.year}')),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(child: OutlinedButton.icon(onPressed: _pickStartTime, icon: const Icon(Icons.access_time), label: Text(_startTime.format(context)))),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: OutlinedButton.icon(onPressed: _pickEndTime, icon: const Icon(Icons.access_time_filled), label: Text(_endTime?.format(context) ?? l10n.plannerPickEndTime))),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(controller: _locationController, decoration: InputDecoration(labelText: l10n.plannerLocationField)),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.plannerCategoryLabel, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              children: [for (final c in plannerTaskCategories) ChoiceChip(label: Text(c), selected: _category == c, onSelected: (_) => setState(() => _category = c))],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(controller: _notesController, maxLines: 3, decoration: InputDecoration(labelText: l10n.goalsReflectionText)),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l10n.plannerCreateEventButton),
            ),
          ],
        ),
      ),
    );
  }
}
