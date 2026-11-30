import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/goals_providers.dart';
import 'data/goals_repository.dart';

const _reflectionPrompts = [
  'What progress did I make today?',
  'What did I learn?',
  'What challenged me?',
  'What could I do differently?',
  'What is my next step?',
  'What am I proud of?',
  'What is preventing progress?',
  'What support do I need?',
  'What did I learn from this setback?',
  'What progress would I like to make next week?',
];

/// §17 — Personal Growth Journal: distinct from Mind & Emotional Wellness'
/// journal, private by default, never surfaced on the Dashboard or sent to
/// Maisha AI automatically.
class PersonalGrowthJournalScreen extends ConsumerStatefulWidget {
  const PersonalGrowthJournalScreen({super.key, this.goalId});
  final String? goalId;

  @override
  ConsumerState<PersonalGrowthJournalScreen> createState() => _PersonalGrowthJournalScreenState();
}

class _PersonalGrowthJournalScreenState extends ConsumerState<PersonalGrowthJournalScreen> {
  String _search = '';

  Future<void> _openEditor(BuildContext context, WidgetRef ref, {GoalReflection? existing}) async {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController(text: existing?.title ?? '');
    final bodyController = TextEditingController(text: existing?.body ?? '');

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(sheetContext).viewInsets.bottom, left: AppSpacing.md, right: AppSpacing.md, top: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(controller: titleController, decoration: InputDecoration(labelText: l10n.goalsJournalTitleOptional)),
            const SizedBox(height: AppSpacing.sm),
            TextField(controller: bodyController, maxLines: 6, decoration: InputDecoration(labelText: l10n.goalsReflectionText)),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              children: [
                for (final prompt in _reflectionPrompts.take(4))
                  ActionChip(label: Text(prompt, style: Theme.of(context).textTheme.bodySmall), onPressed: () => bodyController.text = '$prompt\n${bodyController.text}'),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton(onPressed: () => Navigator.of(sheetContext).pop(true), child: Text(l10n.commonSave)),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );

    if (saved == true && bodyController.text.trim().isNotEmpty) {
      final repo = ref.read(goalsRepositoryProvider);
      if (existing == null) {
        await repo.addReflection(goalId: widget.goalId, title: titleController.text.trim().isEmpty ? null : titleController.text.trim(), body: bodyController.text.trim());
      } else {
        await repo.updateReflection(existing.id, title: titleController.text.trim(), body: bodyController.text.trim());
      }
      ref.invalidate(goalReflectionsProvider);
      if (widget.goalId != null) ref.invalidate(goalReflectionsForGoalProvider(widget.goalId!));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entriesAsync = widget.goalId != null ? ref.watch(goalReflectionsForGoalProvider(widget.goalId!)) : ref.watch(goalReflectionsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goalsJournalTitle)),
      floatingActionButton: FloatingActionButton(onPressed: () => _openEditor(context, ref), child: const Icon(Icons.add)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: TextField(
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: l10n.goalsSearchJournal, isDense: true, border: const OutlineInputBorder()),
              onChanged: (v) => setState(() => _search = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: entriesAsync.when(
              data: (entries) {
                final filtered = _search.isEmpty ? entries : entries.where((e) => e.body.toLowerCase().contains(_search) || (e.title ?? '').toLowerCase().contains(_search)).toList();
                if (filtered.isEmpty) {
                  return EmptyState(icon: Icons.edit_note_outlined, message: l10n.goalsJournalEmpty);
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final entry = filtered[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: ListTile(
                        title: Text(entry.title?.isNotEmpty == true ? entry.title! : l10n.goalsJournalUntitled),
                        subtitle: Text(entry.body, maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: Text('${entry.occurredOn.day}/${entry.occurredOn.month}', style: Theme.of(context).textTheme.bodySmall),
                        onTap: () => _openEditor(context, ref, existing: entry),
                        onLongPress: () async {
                          await ref.read(goalsRepositoryProvider).deleteReflection(entry.id);
                          ref.invalidate(goalReflectionsProvider);
                          if (widget.goalId != null) ref.invalidate(goalReflectionsForGoalProvider(widget.goalId!));
                        },
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Center(child: Text(l10n.goalsCouldNotLoad)),
            ),
          ),
        ],
      ),
    );
  }
}
