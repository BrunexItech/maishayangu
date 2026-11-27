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
          Text(l10n.hisiaMoodSection, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(onPressed: () => _logMood(context, ref), icon: const Icon(Icons.mood_outlined), label: Text(l10n.hisiaLogMood)),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.hisiaRecentCheckins, style: Theme.of(context).textTheme.labelMedium),
          moodLogsAsync.when(
            data: (logs) {
              if (logs.isEmpty) return Text(l10n.hisiaNoCheckinsYet);
              return Column(
                children: [
                  for (final log in logs.take(5))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(_moodFaces[log.scaleValue - 1]),
                      title: Text('${log.occurredAt.day}/${log.occurredAt.month}/${log.occurredAt.year}'),
                      subtitle: log.emotionTags.isEmpty ? null : Text(log.emotionTags.map((t) => _emotionLabel(l10n, t)).join(', ')),
                    ),
                ],
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (error, stackTrace) => Text(l10n.hisiaCouldNotLoad),
          ),
          const Divider(height: AppSpacing.xl),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.hisiaJournalSection, style: Theme.of(context).textTheme.titleMedium),
              TextButton.icon(
                onPressed: () async {
                  await context.push('/mental-wellness/journal/new');
                  ref.invalidate(journalEntriesProvider);
                },
                icon: const Icon(Icons.edit_outlined),
                label: Text(l10n.hisiaAddEntry),
              ),
            ],
          ),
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
          const Divider(height: AppSpacing.xl),
          Text(l10n.hisiaBreathingSection, style: Theme.of(context).textTheme.titleMedium),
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
