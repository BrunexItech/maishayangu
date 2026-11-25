import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/design_system/tokens.dart';
import '../../../app/localization/app_localizations.dart';
import '../data/finance_providers.dart';
import '../domain/mpesa_parser.dart';
import '../domain/mpesa_statement_parser.dart';

/// §6.1 statement import: "User downloads their M-Pesa statement (PDF/CSV)
/// and imports it; the app parses it locally, previews and de-duplicates."
/// Only CSV is supported — see mpesa_statement_parser.dart's own note on
/// why PDF isn't (open_decisions.md #8: the user unlocks/converts the file
/// themselves; this app never touches a PDF password). The preview-before-
/// save step is the same hard requirement the SMS-paste flow already
/// honours (mpesa_paste_screen.dart) — nothing here auto-saves.
class FinanceImportScreen extends ConsumerStatefulWidget {
  const FinanceImportScreen({super.key});

  @override
  ConsumerState<FinanceImportScreen> createState() => _FinanceImportScreenState();
}

class _FinanceImportScreenState extends ConsumerState<FinanceImportScreen> {
  StatementParseResult? _parsed;
  String? _parseError;
  String? _accountId;
  bool _isImporting = false;
  int _importedDone = 0;
  int _importedDuplicates = 0;
  int? _importedTotal;
  String? _importError;

  Future<void> _pickFile() async {
    final l10n = AppLocalizations.of(context);
    final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['csv']);
    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      final text = utf8.decode(bytes);
      final result = parseMpesaStatementCsv(text);
      setState(() {
        _parsed = result;
        _parseError = result == null ? l10n.financeImportNotRecognised : null;
        _importedTotal = null;
        _importError = null;
      });
    } catch (e) {
      setState(() {
        _parsed = null;
        _parseError = l10n.financeImportCouldNotReadFile;
      });
    }
  }

  Future<void> _confirmAndImport() async {
    final l10n = AppLocalizations.of(context);
    final parsed = _parsed;
    if (parsed == null || _accountId == null) return;

    setState(() {
      _isImporting = true;
      _importError = null;
      _importedDone = 0;
      _importedDuplicates = 0;
      _importedTotal = parsed.transactions.length;
    });

    for (final tx in parsed.transactions) {
      try {
        await ref.read(financeRepositoryProvider).createTransaction(
              accountId: _accountId!,
              direction: tx.kind == MpesaTransactionKind.received || tx.kind == MpesaTransactionKind.deposit ? 'income' : 'expense',
              amountMinor: tx.amountMinor,
              occurredAt: tx.occurredAt ?? DateTime.now(),
              counterparty: tx.counterparty,
              mpesaCode: tx.transactionCode,
              source: 'statement',
            );
      } on Exception catch (e) {
        if (e.toString().contains('already been imported')) {
          setState(() => _importedDuplicates++);
          continue;
        }
        setState(() => _importError = l10n.financeCouldNotSaveEntry);
        break;
      }
      setState(() => _importedDone++);
    }

    ref.invalidate(transactionsProvider);
    setState(() => _isImporting = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accountsAsync = ref.watch(accountsProvider);
    final parsed = _parsed;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.financeImportTitle)),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ListView(
          children: [
            Text(l10n.financeImportHelp, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(onPressed: _pickFile, icon: const Icon(Icons.upload_file_outlined), label: Text(l10n.financeImportPickFile)),
            if (_parseError != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(_parseError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            if (parsed != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.financePreviewTitle, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.sm),
                      if (parsed.isEmpty)
                        Text(l10n.financeImportNoneFound)
                      else
                        Text(l10n.financeImportSummary(parsed.transactions.length)),
                      if (parsed.skippedCount > 0) Text(l10n.financeImportSkippedRows(parsed.skippedCount)),
                      if (parsed.unreadableCount > 0) Text(l10n.financeImportUnreadableRows(parsed.unreadableCount)),
                      if (!parsed.isEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        accountsAsync.when(
                          data: (accounts) {
                            if (accounts.isEmpty) return Text(l10n.financeAddAccountShort);
                            _accountId ??= accounts.first.id;
                            return DropdownButtonFormField<String>(
                              initialValue: _accountId,
                              decoration: InputDecoration(labelText: l10n.financeWhichAccount),
                              items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                              onChanged: (value) => setState(() => _accountId = value),
                            );
                          },
                          loading: () => const LinearProgressIndicator(),
                          error: (error, stackTrace) => Text(l10n.financeCouldNotLoadAccountsShort),
                        ),
                        if (_importedTotal != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          LinearProgressIndicator(value: _importedTotal! == 0 ? 1 : (_importedDone + _importedDuplicates) / _importedTotal!),
                          const SizedBox(height: AppSpacing.xs),
                          Text(l10n.financeImportProgress(_importedDone + _importedDuplicates, _importedTotal!)),
                        ],
                        if (_importError != null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(_importError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        ],
                        if (!_isImporting && _importedTotal != null && _importError == null) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Text(l10n.financeImportDone(_importedDone, _importedDuplicates)),
                          const SizedBox(height: AppSpacing.sm),
                          FilledButton(onPressed: () => context.pop(), child: Text(l10n.commonSave)),
                        ] else
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.md),
                            child: ElevatedButton(
                              onPressed: _isImporting ? null : _confirmAndImport,
                              child: _isImporting
                                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                  : Text(l10n.financeImportConfirm),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
