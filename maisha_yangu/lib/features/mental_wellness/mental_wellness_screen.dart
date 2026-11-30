import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/mental_wellness_providers.dart';

// Material's sentiment icon set, not emoji — a consistent, professional
// 1-5 mood scale that renders identically on every platform/font.
const _moodFaces = [
  Icons.sentiment_very_dissatisfied_outlined,
  Icons.sentiment_dissatisfied_outlined,
  Icons.sentiment_neutral_outlined,
  Icons.sentiment_satisfied_outlined,
  Icons.sentiment_very_satisfied_outlined,
];
const _emotionTagKeys = ['happy', 'sad', 'anxious', 'angry', 'tired'];

/// §10 Hisia: mood, journaling, breathing/grounding, and the always-
/// visible crisis entry point ("I need help now" button in the AppBar —
/// reachable in 1 tap from this home screen, satisfying §10's "≤2 taps
/// from anywhere in the module" for every screen this one links to).
class MentalWellnessScreen extends ConsumerWidget {
  const MentalWellnessScreen({super.key});

  String _emotionLabel(AppLocalizations l10n, String key) {
    switch (key) {
      case 'happy':
        return l10n.moodTagHappy;
      case 'sad':
        return l10n.moodTagSad;
      case 'anxious':
        return l10n.moodTagAnxious;
      case 'angry':
        return l10n.moodTagAngry;
      default:
        return l10n.moodTagTired;
    }
  }

  Future<void> _logMood(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    var scaleValue = 3;
    var stressRating = 3;
    var energyRating = 3;
    final selectedTags = <String>{};

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.hisiaLogMood),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.hisiaMoodSection),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: List.generate(
                    _moodFaces.length,
                    (index) => IconButton(
                      iconSize: 28,
                      style: IconButton.styleFrom(
                        backgroundColor: scaleValue == index + 1 ? Theme.of(context).colorScheme.primary : null,
                        foregroundColor: scaleValue == index + 1 ? Theme.of(context).colorScheme.onPrimary : null,
                      ),
                      onPressed: () => setState(() => scaleValue = index + 1),
                      icon: Icon(_moodFaces[index]),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(l10n.hisiaEmotionTags),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final tagKey in _emotionTagKeys)
                      FilterChip(
                        label: Text(_emotionLabel(l10n, tagKey)),
                        selected: selectedTags.contains(tagKey),
                        onSelected: (selected) => setState(() {
                          if (selected) {
                            selectedTags.add(tagKey);
                          } else {
                            selectedTags.remove(tagKey);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('${l10n.hisiaStress}: $stressRating'),
                Slider(
                  value: stressRating.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  onChanged: (value) => setState(() => stressRating = value.round()),
                ),
                Text('${l10n.hisiaEnergy}: $energyRating'),
                Slider(
                  value: energyRating.toDouble(),
                  min: 1,
                  max: 5,
                  divisions: 4,
                  onChanged: (value) => setState(() => energyRating = value.round()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonSave)),
          ],
        ),
      ),
    );
    if (confirmed != true) return;

    await ref.read(mentalWellnessRepositoryProvider).addMoodCheckIn(
          scaleValue: scaleValue,
          emotionTags: selectedTags.toList(),
          stressRating: stressRating,
          energyRating: energyRating,
        );
    ref.invalidate(moodLogsProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.hisiaThanksCheckin)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final moodLogsAsync = ref.watch(moodLogsProvider);
    final journalEntriesAsync = ref.watch(journalEntriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.moduleMoodJournal),
        actions: [
          IconButton(
            icon: const Icon(Icons.sos_outlined, color: AppColors.statusNegative),
            tooltip: l10n.crisisHelpButton,
            onPressed: () => context.push('/crisis'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _QuickActionsRow(
            l10n: l10n,
            onLogMood: () => _logMood(context, ref),
            onAddJournal: () async {
              await context.push('/mental-wellness/journal/new');
              ref.invalidate(journalEntriesProvider);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.hisiaRecentCheckins, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          moodLogsAsync.when(
            data: (logs) {
              if (logs.isEmpty) return EmptyState(icon: Icons.mood_outlined, message: l10n.hisiaNoCheckinsYet);
              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
                child: Column(
                  children: [
                    for (final log in logs.take(5))
                      ListTile(
                        leading: CircleAvatar(backgroundColor: AppColors.softLavender, child: Icon(_moodFaces[log.scaleValue - 1], color: AppColors.secondary)),
                        title: Text('${log.occurredAt.day}/${log.occurredAt.month}/${log.occurredAt.year}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: log.emotionTags.isEmpty ? null : Text(log.emotionTags.map((t) => _emotionLabel(l10n, t)).join(', ')),
                      ),
                  ],
                ),
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (error, stackTrace) => Text(l10n.hisiaCouldNotLoad),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.hisiaJournalSection, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          journalEntriesAsync.when(
            data: (entries) {
              if (entries.isEmpty) return EmptyState(icon: Icons.menu_book_outlined, message: l10n.hisiaJournalNoneYet);
              return Column(
                children: [
                  for (final entry in entries)
                    Card(
                      child: ListTile(
                        title: Text(
                          entry.body.length > 80 ? '${entry.body.substring(0, 80)}…' : entry.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text('${entry.entryType == 'gratitude' ? l10n.hisiaGratitudeType : l10n.hisiaJournalType} · ${entry.occurredAt.day}/${entry.occurredAt.month}/${entry.occurredAt.year}'),
                        onTap: () async {
                          await context.push('/mental-wellness/journal/${entry.id}', extra: entry);
                          ref.invalidate(journalEntriesProvider);
                        },
                      ),
                    ),
                ],
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (error, stackTrace) => Text(l10n.hisiaCouldNotLoad),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.hisiaBreathingSection, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          Card(
            child: ListTile(
              leading: const Icon(Icons.air_outlined),
              title: Text(l10n.hisiaBreathing478Title),
              onTap: () => context.push('/mental-wellness/breathing/478'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.spa_outlined),
              title: Text(l10n.hisiaGrounding54321Title),
              onTap: () => context.push('/mental-wellness/breathing/grounding'),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({required this.l10n, required this.onLogMood, required this.onAddJournal});
  final AppLocalizations l10n;
  final VoidCallback onLogMood;
  final VoidCallback onAddJournal;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _QuickActionChip(icon: Icons.mood_outlined, label: l10n.hisiaLogMood, onTap: onLogMood),
          _QuickActionChip(icon: Icons.edit_outlined, label: l10n.hisiaAddEntry, onTap: onAddJournal),
          _QuickActionChip(icon: Icons.air_outlined, label: l10n.hisiaBreathing478Title, onTap: () => context.push('/mental-wellness/breathing/478')),
          _QuickActionChip(icon: Icons.spa_outlined, label: l10n.hisiaGrounding54321Title, onTap: () => context.push('/mental-wellness/breathing/grounding')),
        ],
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.control),
        onTap: onTap,
        child: Container(
          width: 96,
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(color: AppColors.softLavender, borderRadius: BorderRadius.circular(AppRadius.control)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.secondary),
              const SizedBox(height: 6),
              Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ),
      ),
    );
  }
}
