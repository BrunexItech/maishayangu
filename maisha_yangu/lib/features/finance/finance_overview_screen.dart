import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/amount_input.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/finance_providers.dart';

/// §5.1 finance overview: accounts and recent transactions. No decorative
/// numbers — every figure here comes straight from a provider backed by a
/// real API call, and shows a loading/error/empty state honestly.
class FinanceOverviewScreen extends ConsumerWidget {
  const FinanceOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final accountsAsync = ref.watch(accountsProvider);
    final transactionsAsync = ref.watch(transactionsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.financeTitle)),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/finance/transactions/add'),
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(accountsProvider);
          ref.invalidate(transactionsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.financeAccountsSection, style: Theme.of(context).textTheme.titleMedium),
                TextButton(
                  onPressed: () => context.push('/finance/accounts/add'),
                  child: Text(l10n.financeAddAccount),
                ),
              ],
            ),
            accountsAsync.when(
              data: (accounts) {
                if (accounts.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: EmptyState(icon: Icons.account_balance_wallet_outlined, message: l10n.financeNoAccountsYet),
                  );
                }
                return Column(
                  children: accounts
                      .map((a) => Card(child: ListTile(title: Text(a.name), subtitle: Text(a.type))))
                      .toList(),
                );
              },
              loading: () => const Padding(padding: EdgeInsets.all(AppSpacing.md), child: LinearProgressIndicator()),
              error: (error, stackTrace) => Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(l10n.financeCouldNotLoadAccounts),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextButton.icon(
              onPressed: () => context.push('/finance/mpesa-paste'),
              icon: const Icon(Icons.sms_outlined),
              label: Text(l10n.financePasteMpesa),
            ),
            TextButton.icon(
              onPressed: () => context.push('/finance/import'),
              icon: const Icon(Icons.upload_file_outlined),
              label: Text(l10n.financeImportTitle),
            ),
            TextButton.icon(
              onPressed: () => context.push('/finance/budgets-savings-debts'),
              icon: const Icon(Icons.pie_chart_outline),
              label: Text(l10n.financeBudgetsSavingsDebts),
            ),
            TextButton.icon(
              onPressed: () => context.push('/finance/bills'),
              icon: const Icon(Icons.receipt_outlined),
              label: Text(l10n.financeBillsTitle),
            ),
            TextButton.icon(
              onPressed: () => context.push('/finance/reports'),
              icon: const Icon(Icons.bar_chart_outlined),
              label: Text(l10n.financeViewReports),
            ),
            TextButton.icon(
              onPressed: () => context.push('/shopping'),
              icon: const Icon(Icons.shopping_cart_outlined),
              label: Text(l10n.financeShopping),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.financeRecentTransactions, style: Theme.of(context).textTheme.titleMedium),
            transactionsAsync.when(
              data: (transactions) {
                if (transactions.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: EmptyState(icon: Icons.receipt_long_outlined, message: l10n.financeNoTransactionsYet),
                  );
                }
                return Column(
                  children: transactions.map((t) {
                    final isExpense = t.direction == 'expense' || t.direction == 'fee';
                    return ListTile(
                      leading: Icon(isExpense ? Icons.arrow_upward : Icons.arrow_downward,
                          color: isExpense ? AppColors.statusNegative : AppColors.statusPositive),
                      title: Text(t.counterparty ?? t.direction),
                      subtitle: Text('${t.occurredAt.day}/${t.occurredAt.month}/${t.occurredAt.year}'),
                      trailing: Text(formatMinorAsKsh(t.amountMinor)),
                    );
                  }).toList(),
                );
              },
              loading: () => const Padding(padding: EdgeInsets.all(AppSpacing.md), child: LinearProgressIndicator()),
              error: (error, stackTrace) => Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(l10n.financeCouldNotLoadTransactions),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
