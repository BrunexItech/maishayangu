import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import 'data/wellness_providers.dart';

const _moodFaces = ['😞', '😕', '😐', '🙂', '😄'];

/// §9 (hydration/sleep/fitness) and §10 (mood check-in only, this phase).
/// Every quick-log action here is wired to a real endpoint — nothing here
/// is decorative (§16.1 rule 2).
class WellnessScreen extends ConsumerWidget {
  const WellnessScreen({super.key});

  Future<void> _addSleep(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final bedtime = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 22, minute: 0));
    if (bedtime == null || !context.mounted) return;
    final wake = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 6, minute: 0));
    if (wake == null) return;

    // §9.4: a bedtime in the evening (PM) was last night, i.e. yesterday's
    // date relative to "now" — crossing midnight is the normal case for
    // sleep, not an edge case. If the resulting window still isn't positive
    // (e.g. an early-morning nap), push the wake time a day later instead.
    var startedAt = DateTime(now.year, now.month, now.day, bedtime.hour, bedtime.minute);
    if (bedtime.hour >= 12) {
      startedAt = startedAt.subtract(const Duration(days: 1));
    }
    var endedAt = DateTime(now.year, now.month, now.day, wake.hour, wake.minute);
    if (!endedAt.isAfter(startedAt)) {
      endedAt = endedAt.add(const Duration(days: 1));
    }

    await ref.read(wellnessRepositoryProvider).addSleep(startedAt: startedAt, endedAt: endedAt);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sleep logged.')));
    }
  }

  Future<void> _addActivity(BuildContext context, WidgetRef ref) async {
    final typeController = TextEditingController(text: 'Walking');
    final durationController = TextEditingController(text: '30');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log activity'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: typeController, decoration: const InputDecoration(labelText: 'Activity')),
            TextField(
              controller: durationController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Minutes'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Save')),
        ],
      ),
    );
    if (confirmed != true) return;
    final minutes = int.tryParse(durationController.text);
    if (minutes == null) return;
    await ref.read(wellnessRepositoryProvider).addActivity(type: typeController.text.trim(), durationMinutes: minutes);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Activity logged.')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hydrationTotalAsync = ref.watch(hydrationTotalTodayProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Maji · Usingizi · Mazoezi')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text('Water today', style: Theme.of(context).textTheme.titleMedium),
          hydrationTotalAsync.when(
            data: (totalMl) => Text('$totalMl ml so far', style: Theme.of(context).textTheme.bodyMedium),
            loading: () => const LinearProgressIndicator(),
            error: (error, stackTrace) => const Text('Could not load today\'s total.'),
          ),
          const SizedBox(height: AppSpacing.sm),
          const Wrap(
            spacing: AppSpacing.sm,
            children: [
              _QuickWaterButton(label: 'Glass (250 ml)', amountMl: 250),
              _QuickWaterButton(label: 'Bottle (500 ml)', amountMl: 500),
              _QuickWaterButton(label: '1 L', amountMl: 1000),
            ],
          ),
          const Divider(height: AppSpacing.xl),
          Text('Sleep', style: Theme.of(context).textTheme.titleMedium),
          OutlinedButton.icon(
            onPressed: () => _addSleep(context, ref),
            icon: const Icon(Icons.bedtime_outlined),
            label: const Text('Log last night\'s sleep'),
          ),
          const Divider(height: AppSpacing.xl),
          Text('Movement', style: Theme.of(context).textTheme.titleMedium),
          OutlinedButton.icon(
            onPressed: () => _addActivity(context, ref),
            icon: const Icon(Icons.directions_walk),
            label: const Text('Log activity'),
          ),
          const Divider(height: AppSpacing.xl),
          Text('How are you feeling?', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(
              _moodFaces.length,
              (index) => IconButton(
                iconSize: 32,
                onPressed: () async {
                  await ref.read(wellnessRepositoryProvider).addMoodCheckIn(index + 1);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thanks for checking in.')));
                  }
                },
                icon: Text(_moodFaces[index], style: const TextStyle(fontSize: 28)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickWaterButton extends ConsumerWidget {
  const _QuickWaterButton({required this.label, required this.amountMl});
  final String label;
  final int amountMl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OutlinedButton(
      onPressed: () async {
        await ref.read(wellnessRepositoryProvider).addHydration(amountMl);
        ref.invalidate(hydrationTotalTodayProvider);
      },
      child: Text(label),
    );
  }
}
