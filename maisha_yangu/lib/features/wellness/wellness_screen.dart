import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/wellness_providers.dart';

// Material's sentiment icon set, not emoji — a consistent, professional
// 1-5 mood scale that renders identically on every platform/font.
const _moodFaces = [
  Icons.sentiment_very_dissatisfied_outlined,
  Icons.sentiment_dissatisfied_outlined,
  Icons.sentiment_neutral_outlined,
  Icons.sentiment_satisfied_outlined,
  Icons.sentiment_very_satisfied_outlined,
];

/// §9 (hydration/sleep/fitness) and §10 (mood check-in only, this phase).
/// Every quick-log action here is wired to a real endpoint — nothing here
/// is decorative (§16.1 rule 2).
class WellnessScreen extends ConsumerWidget {
  const WellnessScreen({super.key});

  Future<void> _addSleep(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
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
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.wellnessSleepLogged)));
    }
  }

  Future<void> _addActivity(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final typeController = TextEditingController(text: 'Walking');
    final durationController = TextEditingController(text: '30');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.wellnessLogActivity),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: typeController, decoration: InputDecoration(labelText: l10n.wellnessActivityLabel)),
            TextField(
              controller: durationController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.wellnessMinutes),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonSave)),
        ],
      ),
    );
    if (confirmed != true) return;
    final minutes = int.tryParse(durationController.text);
    if (minutes == null) return;
    await ref.read(wellnessRepositoryProvider).addActivity(type: typeController.text.trim(), durationMinutes: minutes);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.wellnessActivityLogged)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final hydrationTotalAsync = ref.watch(hydrationTotalTodayProvider);

    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.wellnessTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _SectionCard(
            icon: Icons.water_drop,
            iconColor: colorScheme.primary,
            title: l10n.wellnessWaterToday,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                hydrationTotalAsync.when(
                  data: (totalMl) =>
                      Text(l10n.wellnessMlSoFar(totalMl.toString()), style: Theme.of(context).textTheme.bodyMedium),
                  loading: () => const LinearProgressIndicator(),
                  error: (error, stackTrace) => Text(l10n.wellnessCouldNotLoadTotal),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    _QuickWaterButton(label: l10n.wellnessGlass, amountMl: 250),
                    _QuickWaterButton(label: l10n.wellnessBottle, amountMl: 500),
                    _QuickWaterButton(label: l10n.wellnessOneLitre, amountMl: 1000),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _SectionCard(
            icon: Icons.bedtime,
            iconColor: colorScheme.secondary,
            title: l10n.wellnessSleepSection,
            child: OutlinedButton.icon(
              onPressed: () => _addSleep(context, ref),
              icon: const Icon(Icons.bedtime_outlined),
              label: Text(l10n.wellnessLogSleep),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _SectionCard(
            icon: Icons.directions_run,
            iconColor: AppColors.statusPositive,
            title: l10n.wellnessMovementSection,
            child: OutlinedButton.icon(
              onPressed: () => _addActivity(context, ref),
              icon: const Icon(Icons.directions_walk),
              label: Text(l10n.wellnessLogActivity),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _SectionCard(
            icon: Icons.self_improvement,
            iconColor: AppColors.statusWarning,
            title: l10n.wellnessHowFeeling,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                _moodFaces.length,
                (index) => IconButton(
                  iconSize: 32,
                  style: IconButton.styleFrom(backgroundColor: colorScheme.primaryContainer),
                  onPressed: () async {
                    await ref.read(wellnessRepositoryProvider).addMoodCheckIn(index + 1);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.wellnessThanksCheckin)));
                    }
                  },
                  icon: Icon(_moodFaces[index], color: colorScheme.primary),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.icon, required this.iconColor, required this.title, required this.child});
  final IconData icon;
  final Color iconColor;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(backgroundColor: iconColor.withValues(alpha: 0.12), child: Icon(icon, color: iconColor)),
                const SizedBox(width: AppSpacing.sm),
                Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            child,
          ],
        ),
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
