import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/amount_input.dart';
import 'data/finance_providers.dart';
import 'data/offline_transaction_providers.dart';

/// §5.2/§5.3 quick income/expense entry — reachable within 2 taps of Home
/// per §3. [initialDirection] lets the quick-log sheet jump straight to
/// "expense" or "income" without an extra toggle tap.
///
/// Writes go through OfflineTransactionService (§1 principle 7, §14.2):
/// saved to the local encrypted cache immediately — this is the one flow
/// §3 names explicitly ("quick log... saved locally in under 300ms; works
/// offline") — then queued for the server. The account list above still
/// needs a network round trip to load (it isn't cached locally yet); that
/// gap is tracked in docs/architecture/roadmap.md as the next increment of
/// the same pattern, not a redesign.
class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key, this.initialDirection = 'expense'});

  final String initialDirection;

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  final _amountController = TextEditingController();
  final _counterpartyController = TextEditingController();
  late String _direction = widget.initialDirection;
  String? _accountId;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _amountController.dispose();
    _counterpartyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final amountMinor = parseAmountMinor(_amountController.text);
    if (amountMinor == null) {
      setState(() => _errorMessage = l10n.financeEnterValidAmount);
      return;
    }
    if (_accountId == null) {
      setState(() => _errorMessage = l10n.financeChooseAccount);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await ref.read(offlineTransactionServiceProvider).logTransactionOfflineFirst(
            accountId: _accountId!,
            direction: _direction,
            amountMinor: amountMinor,
            occurredAt: DateTime.now(),
            counterparty: _counterpartyController.text.trim().isEmpty ? null : _counterpartyController.text.trim(),
          );
      ref.invalidate(transactionsProvider);
      if (mounted) context.pop();
    } catch (e) {
      setState(() => _errorMessage = l10n.financeCouldNotSaveEntry);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accountsAsync = ref.watch(accountsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(_direction == 'income' ? l10n.financeAddIncomeTitle : l10n.financeAddExpenseTitle)),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'expense', label: Text(l10n.financeExpense)),
                ButtonSegment(value: 'income', label: Text(l10n.financeIncome)),
              ],
              selected: {_direction},
              onSelectionChanged: (selection) => setState(() => _direction = selection.first),
            ),
            const SizedBox(height: AppSpacing.md),
            AmountInput(controller: _amountController),
            const SizedBox(height: AppSpacing.md),
            accountsAsync.when(
              data: (accounts) {
                if (accounts.isEmpty) {
                  return Text(l10n.financeAddAccountFirst);
                }
                _accountId ??= accounts.first.id;
                return DropdownButtonFormField<String>(
                  initialValue: _accountId,
                  decoration: InputDecoration(labelText: l10n.financeAccount),
                  items: accounts.map((a) => DropdownMenuItem(value: a.id, child: Text(a.name))).toList(),
                  onChanged: (value) => setState(() => _accountId = value),
                );
              },
              loading: () => const LinearProgressIndicator(),
              error: (error, stackTrace) => Text(l10n.financeCouldNotLoadAccountsShort),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _counterpartyController,
              decoration: InputDecoration(labelText: l10n.financeFromTo),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              onPressed: _isSubmitting ? null : _submit,
              child: _isSubmitting
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(l10n.commonSave),
            ),
          ],
        ),
      ),
    );
  }
}
