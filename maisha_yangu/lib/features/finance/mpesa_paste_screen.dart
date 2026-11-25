import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/amount_input.dart';
import 'data/finance_providers.dart';
import 'domain/mpesa_parser.dart';

/// §6.1-6.2: paste or share an M-Pesa confirmation; parsed entirely on this
/// device (lib/features/finance/domain/mpesa_parser.dart), then shown back
/// to the user as an editable preview they must explicitly approve before
/// anything is saved — the spec requires this preview step, never a silent
/// auto-save.
class MpesaPasteScreen extends ConsumerStatefulWidget {
  const MpesaPasteScreen({super.key});

  @override
  ConsumerState<MpesaPasteScreen> createState() => _MpesaPasteScreenState();
}

class _MpesaPasteScreenState extends ConsumerState<MpesaPasteScreen> {
  final _textController = TextEditingController();
  ParsedMpesaTransaction? _parsed;
  String? _parseError;
  String? _accountId;
  bool _isSubmitting = false;
  String? _saveError;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _parse() {
    final result = parseMpesaSms(_textController.text);
    setState(() {
      _parsed = result.transaction;
      _parseError = result.error;
      _saveError = null;
    });
  }

  Future<void> _confirmAndSave() async {
    final l10n = AppLocalizations.of(context);
    final parsed = _parsed!;
    if (_accountId == null) {
      setState(() => _saveError = l10n.financeChooseAccountForThis);
      return;
    }
    setState(() {
      _isSubmitting = true;
      _saveError = null;
    });
    try {
      final isIncome = parsed.kind == MpesaTransactionKind.received || parsed.kind == MpesaTransactionKind.deposit;
      await ref.read(financeRepositoryProvider).createTransaction(
            accountId: _accountId!,
            direction: isIncome ? 'income' : 'expense',
            amountMinor: parsed.amountMinor,
            occurredAt: parsed.occurredAt ?? DateTime.now(),
            counterparty: parsed.counterparty,
            mpesaCode: parsed.transactionCode,
            source: 'paste',
          );
      // §6.2: the transaction fee is its own expense line (category: Fees), never folded into the main amount.
      if (parsed.costMinor != null && parsed.costMinor! > 0) {
        await ref.read(financeRepositoryProvider).createTransaction(
              accountId: _accountId!,
              direction: 'fee',
              amountMinor: parsed.costMinor!,
              occurredAt: parsed.occurredAt ?? DateTime.now(),
              notes: l10n.financeMpesaTransactionCost,
              source: 'paste',
            );
      }
      ref.invalidate(transactionsProvider);
      if (mounted) context.pop();
    } on Exception catch (e) {
      final message = e.toString();
      setState(() => _saveError =
          message.contains('already been imported') ? l10n.financeAlreadyImported : l10n.financeCouldNotSaveEntry);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accountsAsync = ref.watch(accountsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.financePasteMpesaTitle)),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: ListView(
          children: [
            TextField(
              controller: _textController,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: l10n.financePasteMpesaHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ElevatedButton(onPressed: _parse, child: Text(l10n.financeReadMessage)),
            if (_parseError != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(_parseError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            if (_parsed != null) ...[
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.financePreviewTitle, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.sm),
                      Text(l10n.financePreviewAmount(formatMinorAsKsh(_parsed!.amountMinor))),
                      Text(l10n.financePreviewType(_parsed!.kind.name)),
                      if (_parsed!.counterparty != null) Text(l10n.financePreviewWith(_parsed!.counterparty!)),
                      if (_parsed!.costMinor != null && _parsed!.costMinor! > 0)
                        Text(l10n.financePreviewFee(formatMinorAsKsh(_parsed!.costMinor!))),
                      Text(l10n.financePreviewCode(_parsed!.transactionCode)),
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
                      if (_saveError != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(_saveError!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      ElevatedButton(
                        onPressed: _isSubmitting ? null : _confirmAndSave,
                        child: _isSubmitting
                            ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(l10n.financeLooksRightSave),
                      ),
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
