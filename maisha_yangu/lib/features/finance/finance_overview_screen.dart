import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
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
    final accountsAsync = ref.watch(accountsProvider);
    final transactionsAsync = ref.watch(transactionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pesa Yangu')),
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
                Text('Accounts', style: Theme.of(context).textTheme.titleMedium),
                TextButton(
                  onPressed: () => context.push('/finance/accounts/add'),
                  child: const Text('Add account'),
                ),
              ],
            ),
            accountsAsync.when(
              data: (accounts) {
                if (accounts.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: EmptyState(
                      icon: Icons.account_balance_wallet_outlined,
                      message: 'No accounts yet. Add your M-Pesa, bank or cash account to start tracking.',
                    ),
                  );
                }
                return Column(
                  children: accounts
                      .map((a) => Card(child: ListTile(title: Text(a.name), subtitle: Text(a.type))))
                      .toList(),
                );
              },
              loading: () => const Padding(padding: EdgeInsets.all(AppSpacing.md), child: LinearProgressIndicator()),
              error: (error, stackTrace) => const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text('Could not load accounts. Pull down to try again.'),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextButton.icon(
              onPressed: () => context.push('/finance/mpesa-paste'),
              icon: const Icon(Icons.sms_outlined),
              label: const Text('Paste an M-Pesa message'),
            ),
            TextButton.icon(
              onPressed: () => context.push('/finance/budgets-savings-debts'),
              icon: const Icon(Icons.pie_chart_outline),
              label: const Text('Budgets, savings & debts'),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Recent transactions', style: Theme.of(context).textTheme.titleMedium),
            transactionsAsync.when(
              data: (transactions) {
                if (transactions.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: EmptyState(icon: Icons.receipt_long_outlined, message: 'Nothing logged here yet.'),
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
              error: (error, stackTrace) => const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Text('Could not load transactions. Pull down to try again.'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
