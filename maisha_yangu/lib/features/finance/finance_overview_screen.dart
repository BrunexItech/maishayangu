import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/amount_input.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/finance_providers.dart';
import 'data/finance_repository.dart';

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
            _QuickActionsRow(l10n: l10n),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n.financeAccountsSection, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                TextButton(
                  onPressed: () => context.push('/finance/accounts/add'),
                  child: Text(l10n.financeAddAccount),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            accountsAsync.when(
              data: (accounts) {
                if (accounts.isEmpty) {
                  return EmptyState(icon: Icons.account_balance_wallet_outlined, message: l10n.financeNoAccountsYet);
                }
                return Column(children: accounts.map((a) => _AccountCard(account: a)).toList());
              },
              loading: () => const Padding(padding: EdgeInsets.all(AppSpacing.md), child: LinearProgressIndicator()),
              error: (error, stackTrace) => Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(l10n.financeCouldNotLoadAccounts),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.financeRecentTransactions, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSpacing.sm),
            transactionsAsync.when(
              data: (transactions) {
                if (transactions.isEmpty) {
                  return EmptyState(icon: Icons.receipt_long_outlined, message: l10n.financeNoTransactionsYet);
                }
                return Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
                  child: Column(
                    children: [
                      for (final t in transactions) _TransactionTile(transaction: t),
                    ],
                  ),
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

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account});
  final FinanceAccount account;

  IconData get _icon => switch (account.type) {
        'mpesa' => Icons.phone_iphone_outlined,
        'bank' => Icons.account_balance_outlined,
        'cash' => Icons.payments_outlined,
        _ => Icons.account_balance_wallet_outlined,
      };

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: AppColors.softTeal, child: Icon(_icon, color: AppColors.secondary)),
        title: Text(account.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(account.type),
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.transaction});
  final FinanceTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.direction == 'expense' || transaction.direction == 'fee';
    final color = isExpense ? AppColors.statusNegative : AppColors.statusPositive;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(isExpense ? Icons.arrow_upward : Icons.arrow_downward, color: color),
      ),
      title: Text(transaction.counterparty ?? transaction.direction, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Text('${transaction.occurredAt.day}/${transaction.occurredAt.month}/${transaction.occurredAt.year}'),
      trailing: Text(
        formatMinorAsKsh(transaction.amountMinor),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({required this.l10n});
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _QuickActionChip(icon: Icons.sms_outlined, label: l10n.financePasteMpesa, onTap: () => context.push('/finance/mpesa-paste')),
          _QuickActionChip(icon: Icons.upload_file_outlined, label: l10n.financeImportTitle, onTap: () => context.push('/finance/import')),
          _QuickActionChip(icon: Icons.pie_chart_outline, label: l10n.financeBudgetsSavingsDebts, onTap: () => context.push('/finance/budgets-savings-debts')),
          _QuickActionChip(icon: Icons.receipt_outlined, label: l10n.financeBillsTitle, onTap: () => context.push('/finance/bills')),
          _QuickActionChip(icon: Icons.bar_chart_outlined, label: l10n.financeViewReports, onTap: () => context.push('/finance/reports')),
          _QuickActionChip(icon: Icons.shopping_cart_outlined, label: l10n.financeShopping, onTap: () => context.push('/shopping')),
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
          decoration: BoxDecoration(color: AppColors.softTeal, borderRadius: BorderRadius.circular(AppRadius.control)),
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
