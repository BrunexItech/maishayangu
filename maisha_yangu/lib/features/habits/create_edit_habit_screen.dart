import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/habits_providers.dart';
import 'data/habits_repository.dart';
import 'domain/habit_frequency.dart';
import 'domain/habit_icons.dart';
import 'domain/habit_templates.dart';

const _kCategories = ['Health', 'Fitness', 'Mindfulness', 'Productivity', 'Personal Care', 'Learning', 'Lifestyle'];
const _kWeekDays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']; // index = backend day (0=Sun)

/// §8 Create/Edit Habit — a single structured form covering name,
/// description, category, icon, frequency, schedule time, target/tracking
/// type and streak settings. [existingHabit] switches it into edit mode;
/// [template] pre-fills from a template (§14 "must not create habits
/// automatically without user confirmation" — this only pre-fills).
class CreateEditHabitScreen extends ConsumerStatefulWidget {
  const CreateEditHabitScreen({super.key, this.existingHabit, this.template});
  final Habit? existingHabit;
  final HabitTemplate? template;

  @override
  ConsumerState<CreateEditHabitScreen> createState() => _CreateEditHabitScreenState();
}

class _CreateEditHabitScreenState extends ConsumerState<CreateEditHabitScreen> {
  late final _nameController = TextEditingController(text: widget.existingHabit?.name ?? widget.template?.name ?? '');
  late final _descController = TextEditingController(text: widget.existingHabit?.description ?? widget.template?.description ?? '');
  late final _targetController = TextEditingController(
    text: (widget.existingHabit?.targetValue ?? widget.template?.targetValue)?.toStringAsFixed(0) ?? '',
  );
  late final _targetUnitController = TextEditingController(text: widget.existingHabit?.targetUnit ?? widget.template?.targetUnit ?? '');

  late String? _category = widget.existingHabit?.category ?? widget.template?.category;
  late String _icon = widget.existingHabit?.icon ?? widget.template?.icon ?? habitIconIds.first;
  late HabitFrequencyType _frequencyType = widget.existingHabit?.frequency.type ?? widget.template?.frequency.type ?? HabitFrequencyType.daily;
  late Set<int> _specificDays = (widget.existingHabit?.frequency.days ?? widget.template?.frequency.days ?? const []).toSet();
  late int _timesPerWeek = widget.existingHabit?.frequency.count ?? 3;
  late int _everyNDays = widget.existingHabit?.frequency.n ?? 2;
  late String _scheduleTime = widget.existingHabit?.scheduleTime ?? 'anytime';
  late bool _streaksEnabled = widget.existingHabit?.streaksEnabled ?? true;
  late String _trackingType = widget.existingHabit?.trackingType ?? widget.template?.trackingType ?? 'simple';
  bool _saving = false;

  HabitFrequency get _frequency => switch (_frequencyType) {
        HabitFrequencyType.daily => const HabitFrequency.daily(),
        HabitFrequencyType.timesPerWeek => HabitFrequency.timesPerWeek(_timesPerWeek),
        HabitFrequencyType.specificDays => HabitFrequency.specificDays(_specificDays.toList()),
        HabitFrequencyType.everyNDays => HabitFrequency.everyNDays(_everyNDays),
      };

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.commonInvalidInput)));
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(habitsRepositoryProvider);
    final targetValue = double.tryParse(_targetController.text);
    try {
      if (widget.existingHabit != null) {
        await repo.updateHabit(
          widget.existingHabit!.id,
          name: _nameController.text.trim(),
          category: _category,
          description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
          frequency: _frequency,
          streaksEnabled: _streaksEnabled,
          trackingType: _trackingType,
          targetValue: _trackingType == 'simple' ? null : targetValue,
          targetUnit: _trackingType == 'simple' ? null : _targetUnitController.text.trim(),
          icon: _icon,
          scheduleTime: _scheduleTime,
        );
      } else {
        await repo.createHabit(
          name: _nameController.text.trim(),
          category: _category,
          description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
          frequency: _frequency,
          streaksEnabled: _streaksEnabled,
          trackingType: _trackingType,
          targetValue: _trackingType == 'simple' ? null : targetValue,
          targetUnit: _trackingType == 'simple' ? null : _targetUnitController.text.trim(),
          icon: _icon,
          scheduleTime: _scheduleTime,
        );
      }
      invalidateAllHabitsData(ref);
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEdit = widget.existingHabit != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? l10n.habitsEditHabit : l10n.habitsNewHabit)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          TextField(controller: _nameController, decoration: InputDecoration(labelText: l10n.habitsName)),
          const SizedBox(height: AppSpacing.sm),
          TextField(controller: _descController, maxLines: 2, decoration: InputDecoration(labelText: l10n.habitsDescriptionOptional)),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.habitsCategory, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              for (final c in _kCategories) ChoiceChip(label: Text(c), selected: _category == c, onSelected: (v) => setState(() => _category = v ? c : null)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.habitsIcon, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final id in habitIconIds)
                InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  onTap: () => setState(() => _icon = id),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: _icon == id ? AppColors.softLavender : AppColors.card(context),
                      border: Border.all(color: _icon == id ? AppColors.primary : AppColors.borderFor(context)),
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                    child: Icon(habitIconFor(id), color: _icon == id ? AppColors.primary : AppColors.textSecondaryFor(context)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.habitsFrequency, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              ChoiceChip(label: Text(l10n.habitsFrequencyDaily), selected: _frequencyType == HabitFrequencyType.daily, onSelected: (_) => setState(() => _frequencyType = HabitFrequencyType.daily)),
              ChoiceChip(label: Text(l10n.habitsFrequencyTimesPerWeek), selected: _frequencyType == HabitFrequencyType.timesPerWeek, onSelected: (_) => setState(() => _frequencyType = HabitFrequencyType.timesPerWeek)),
              ChoiceChip(label: Text(l10n.habitsFrequencySpecificDays), selected: _frequencyType == HabitFrequencyType.specificDays, onSelected: (_) => setState(() => _frequencyType = HabitFrequencyType.specificDays)),
              ChoiceChip(label: Text(l10n.habitsFrequencyEveryNDays), selected: _frequencyType == HabitFrequencyType.everyNDays, onSelected: (_) => setState(() => _frequencyType = HabitFrequencyType.everyNDays)),
            ],
          ),
          if (_frequencyType == HabitFrequencyType.timesPerWeek) ...[
            const SizedBox(height: AppSpacing.sm),
            Slider(value: _timesPerWeek.toDouble(), min: 1, max: 7, divisions: 6, label: '$_timesPerWeek', onChanged: (v) => setState(() => _timesPerWeek = v.round())),
            Text(l10n.habitsTimesPerWeekValue(_timesPerWeek)),
          ],
          if (_frequencyType == HabitFrequencyType.specificDays) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (var i = 0; i < 7; i++)
                  FilterChip(
                    label: Text(_kWeekDays[i]),
                    selected: _specificDays.contains(i),
                    onSelected: (v) => setState(() => v ? _specificDays.add(i) : _specificDays.remove(i)),
                  ),
              ],
            ),
          ],
          if (_frequencyType == HabitFrequencyType.everyNDays) ...[
            const SizedBox(height: AppSpacing.sm),
            Slider(value: _everyNDays.toDouble(), min: 2, max: 14, divisions: 12, label: '$_everyNDays', onChanged: (v) => setState(() => _everyNDays = v.round())),
            Text(l10n.habitsEveryNDaysValue(_everyNDays)),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(l10n.habitsScheduleTime, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              ChoiceChip(label: Text(l10n.habitsTimeMorning), selected: _scheduleTime == 'morning', onSelected: (_) => setState(() => _scheduleTime = 'morning')),
              ChoiceChip(label: Text(l10n.habitsTimeAfternoon), selected: _scheduleTime == 'afternoon', onSelected: (_) => setState(() => _scheduleTime = 'afternoon')),
              ChoiceChip(label: Text(l10n.habitsTimeEvening), selected: _scheduleTime == 'evening', onSelected: (_) => setState(() => _scheduleTime = 'evening')),
              ChoiceChip(label: Text(l10n.habitsTimeAnytime), selected: _scheduleTime == 'anytime', onSelected: (_) => setState(() => _scheduleTime = 'anytime')),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.habitsTrackingType, style: Theme.of(context).textTheme.labelLarge),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              ChoiceChip(label: Text(l10n.habitsTrackingSimple), selected: _trackingType == 'simple', onSelected: (_) => setState(() => _trackingType = 'simple')),
              ChoiceChip(label: Text(l10n.habitsTrackingNumeric), selected: _trackingType == 'numeric', onSelected: (_) => setState(() => _trackingType = 'numeric')),
              ChoiceChip(label: Text(l10n.habitsTrackingDuration), selected: _trackingType == 'duration', onSelected: (_) => setState(() => _trackingType = 'duration')),
            ],
          ),
          if (_trackingType != 'simple') ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(child: TextField(controller: _targetController, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.habitsTargetValue))),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: TextField(controller: _targetUnitController, decoration: InputDecoration(labelText: l10n.habitsTargetUnit))),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.habitsEnableStreaks),
            value: _streaksEnabled,
            onChanged: (v) => setState(() => _streaksEnabled = v),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }
}
