import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/mental_wellness_providers.dart';
import 'data/mental_wellness_repository.dart';

/// §10 journaling: "logging can always be skipped; no forced positivity;
/// entries can be deleted." Prompts are optional and shown as plain
/// suggestions, never required before saving.
class JournalEntryScreen extends ConsumerStatefulWidget {
  const JournalEntryScreen({super.key, this.existing});

  final JournalEntry? existing;

  @override
  ConsumerState<JournalEntryScreen> createState() => _JournalEntryScreenState();
}

class _JournalEntryScreenState extends ConsumerState<JournalEntryScreen> {
  late final _bodyController = TextEditingController(text: widget.existing?.body ?? '');
  late String _entryType = widget.existing?.entryType ?? 'journal';
  String? _promptKey;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _promptKey = widget.existing?.promptKey;
  }

  @override
  void dispose() {
    _bodyController.dispose();
    super.dispose();
  }

  List<MapEntry<String, String>> _promptsFor(AppLocalizations l10n) {
    if (_entryType == 'gratitude') {
      return [
        MapEntry('gratitude_three_things', l10n.journalPromptGratitude1),
        MapEntry('gratitude_who_helped', l10n.journalPromptGratitude2),
      ];
    }
    return [
      MapEntry('journal_on_your_mind', l10n.journalPromptJournal1),
      MapEntry('journal_went_well', l10n.journalPromptJournal2),
    ];
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    if (_bodyController.text.trim().isEmpty) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final repo = ref.read(mentalWellnessRepositoryProvider);
      if (widget.existing != null) {
        await repo.updateJournalEntry(widget.existing!.id, _bodyController.text.trim());
      } else {
        await repo.addJournalEntry(entryType: _entryType, promptKey: _promptKey, body: _bodyController.text.trim());
      }
      ref.invalidate(journalEntriesProvider);
      if (mounted) context.pop();
    } catch (e) {
      setState(() => _errorMessage = l10n.hisiaCouldNotSaveEntry);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.hisiaDeleteConfirmTitle),
        content: Text(l10n.hisiaDeleteConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.hisiaDeleteEntry)),
        ],
      ),
    );
    if (confirmed != true || widget.existing == null) return;
    await ref.read(mentalWellnessRepositoryProvider).deleteJournalEntry(widget.existing!.id);
    ref.invalidate(journalEntriesProvider);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEditing = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? l10n.hisiaEditEntryTitle : l10n.hisiaNewEntryTitle),
        actions: [
          if (isEditing) IconButton(icon: const Icon(Icons.delete_outline), tooltip: l10n.hisiaDeleteEntry, onPressed: _delete),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (!isEditing) ...[
            DropdownButtonFormField<String>(
              initialValue: _entryType,
              decoration: InputDecoration(labelText: l10n.hisiaEntryTypeLabel),
              items: [
                DropdownMenuItem(value: 'journal', child: Text(l10n.hisiaJournalType)),
                DropdownMenuItem(value: 'gratitude', child: Text(l10n.hisiaGratitudeType)),
              ],
              onChanged: (value) => setState(() {
                _entryType = value ?? _entryType;
                _promptKey = null;
              }),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String?>(
              initialValue: _promptKey,
              decoration: InputDecoration(labelText: l10n.hisiaPromptLabel),
              items: [
                DropdownMenuItem<String?>(value: null, child: Text(l10n.hisiaPromptNone)),
                for (final prompt in _promptsFor(l10n)) DropdownMenuItem<String?>(value: prompt.key, child: Text(prompt.value)),
              ],
              onChanged: (value) => setState(() => _promptKey = value),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          TextField(
            controller: _bodyController,
            minLines: 6,
            maxLines: 20,
            decoration: InputDecoration(hintText: l10n.hisiaBodyHint, border: const OutlineInputBorder()),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            onPressed: _isSubmitting ? null : _save,
            child: _isSubmitting
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }
}
