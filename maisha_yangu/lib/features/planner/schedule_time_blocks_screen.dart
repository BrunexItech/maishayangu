import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/planner_providers.dart';

/// §11 — Schedule & Time Blocking: allocate periods of a day to activities.
class ScheduleTimeBlocksScreen extends ConsumerStatefulWidget {
  const ScheduleTimeBlocksScreen({super.key});

  @override
  ConsumerState<ScheduleTimeBlocksScreen> createState() => _ScheduleTimeBlocksScreenState();
}

class _ScheduleTimeBlocksScreenState extends ConsumerState<ScheduleTimeBlocksScreen> {
  DateTime _date = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  Future<void> _addBlock() async {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController();
    TimeOfDay start = const TimeOfDay(hour: 9, minute: 0);
    TimeOfDay end = const TimeOfDay(hour: 10, minute: 0);

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(l10n.plannerNewTimeBlock),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleController, decoration: InputDecoration(labelText: l10n.plannerTitleField)),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showTimePicker(context: dialogContext, initialTime: start);
                        if (picked != null) setDialogState(() => start = picked);
                      },
                      child: Text(start.format(dialogContext)),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showTimePicker(context: dialogContext, initialTime: end);
                        if (picked != null) setDialogState(() => end = picked);
                      },
                      child: Text(end.format(dialogContext)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(l10n.commonCancel)),
            FilledButton(onPressed: () => Navigator.of(dialogContext).pop(true), child: Text(l10n.commonSave)),
          ],
        ),
      ),
    );

    if (result == true && titleController.text.trim().isNotEmpty) {
      String fmt(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
      await ref.read(plannerRepositoryProvider).createTimeBlock(title: titleController.text.trim(), date: _date, startTime: fmt(start), endTime: fmt(end));
      ref.invalidate(timeBlocksForDateProvider(_date));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final blocksAsync = ref.watch(timeBlocksForDateProvider(_date));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.plannerScheduleTitle)),
      floatingActionButton: FloatingActionButton(onPressed: _addBlock, child: const Icon(Icons.add)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 365)));
                if (picked != null) setState(() => _date = picked);
              },
              icon: const Icon(Icons.event_outlined),
              label: Text('${_date.day}/${_date.month}/${_date.year}'),
            ),
          ),
          Expanded(
            child: blocksAsync.when(
              data: (blocks) {
                if (blocks.isEmpty) {
                  return EmptyState(icon: Icons.schedule_outlined, message: l10n.plannerNoTimeBlocksYet, action: FilledButton(onPressed: _addBlock, child: Text(l10n.plannerNewTimeBlock)));
                }
                final sorted = [...blocks]..sort((a, b) => a.startTime.compareTo(b.startTime));
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  itemCount: sorted.length,
                  itemBuilder: (context, index) {
                    final b = sorted[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: ListTile(
                        leading: const Icon(Icons.schedule_outlined, color: AppColors.primary),
                        title: Text(b.title),
                        subtitle: Text('${b.startTime} – ${b.endTime}${b.category != null ? ' · ${b.category}' : ''}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await ref.read(plannerRepositoryProvider).deleteTimeBlock(b.id);
                            ref.invalidate(timeBlocksForDateProvider(_date));
                          },
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => EmptyState(icon: Icons.cloud_off_outlined, message: l10n.plannerCouldNotLoad),
            ),
          ),
        ],
      ),
    );
  }
}
