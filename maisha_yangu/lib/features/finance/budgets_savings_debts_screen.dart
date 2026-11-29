import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/amount_input.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/finance_providers.dart';
import 'data/finance_repository.dart';

/// §5.5 budgets, §5.7 savings goals, §5.8 debts — grouped into one screen
/// with tabs to keep navigation simple; each tab is a real, independently
/// wired list + add flow against the backend. Lender-type and account-type
/// dropdown options are brand names / short codes (Fuliza, M-Shwari, SACCO
/// loan...) shown as-is rather than through the localization system, same
/// treatment as account types in add_account_screen.dart.
class BudgetsSavingsDebtsScreen extends StatelessWidget {
  const BudgetsSavingsDebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.financeBudgetsSavingsDebts),
          bottom: TabBar(tabs: [
            Tab(text: l10n.financeTabBudgets),
            Tab(text: l10n.financeTabSavings),
            Tab(text: l10n.financeTabDebts),
          ]),
        ),
        body: const TabBarView(children: [_BudgetsTab(), _SavingsTab(), _DebtsTab()]),
      ),
    );
  }
}

class _BudgetsTab extends ConsumerWidget {
  const _BudgetsTab();

  Future<void> _addBudget(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final categoriesAsync = ref.read(categoriesProvider);
    final categories = await categoriesAsync.when(
      data: (value) async => value,
      loading: () async => ref.read(financeRepositoryProvider).listCategories(),
      error: (error, stackTrace) async => <TransactionCategory>[],
    );
    final expenseCategories = categories.where((c) => c.kind == 'expense').toList();
    if (expenseCategories.isEmpty || !context.mounted) return;

    final amountController = TextEditingController();
    var categoryId = expenseCategories.first.id;
    var periodType = 'monthly';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.financeNewBudget),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: categoryId,
                decoration: InputDecoration(labelText: l10n.financeCategory),
                items: expenseCategories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                onChanged: (value) => setState(() => categoryId = value!),
              ),
              DropdownButtonFormField<String>(
                initialValue: periodType,
                decoration: InputDecoration(labelText: l10n.financePeriod),
                items: [
                  DropdownMenuItem(value: 'weekly', child: Text(l10n.financePeriodWeekly)),
                  DropdownMenuItem(value: 'monthly', child: Text(l10n.financePeriodMonthly)),
                  DropdownMenuItem(value: 'pay_cycle', child: Text(l10n.financePeriodPayCycle)),
                ],
                onChanged: (value) => setState(() => periodType = value!),
              ),
              AmountInput(controller: amountController, label: l10n.financeBudgetAmount),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonSave)),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    final amountMinor = parseAmountMinor(amountController.text);
    if (amountMinor == null) return;

    await ref.read(financeRepositoryProvider).createBudget(
          categoryId: categoryId,
          periodType: periodType,
          amountMinor: amountMinor,
        );
    ref.invalidate(budgetsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final budgetsAsync = ref.watch(budgetsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addBudget(context, ref),
        child: const Icon(Icons.add),
      ),
      body: budgetsAsync.when(
        data: (budgets) {
          if (budgets.isEmpty) {
            return EmptyState(icon: Icons.pie_chart_outline, message: l10n.financeNoBudgetsYet);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: budgets.length,
            itemBuilder: (context, index) => Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.financeAccent,
                  child: Icon(Icons.pie_chart, color: Theme.of(context).colorScheme.primary),
                ),
                title: Text(
                  formatMinorAsKsh(budgets[index].amountMinor),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(budgets[index].periodType),
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.financeCouldNotLoadBudgets,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(budgetsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }
}

class _SavingsTab extends ConsumerWidget {
  const _SavingsTab();

  Future<void> _addSavingsGoal(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final titleController = TextEditingController();
    final targetController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.financeNewSavingsGoal),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleController, decoration: InputDecoration(labelText: l10n.financeGoalTitle)),
            AmountInput(controller: targetController, label: l10n.financeTarget),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonSave)),
        ],
      ),
    );
    if (confirmed != true) return;
    final targetMinor = parseAmountMinor(targetController.text);
    if (targetMinor == null || titleController.text.trim().isEmpty) return;

    await ref.read(financeRepositoryProvider).createSavingsGoal(title: titleController.text.trim(), targetMinor: targetMinor);
    ref.invalidate(savingsGoalsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final goalsAsync = ref.watch(savingsGoalsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addSavingsGoal(context, ref),
        child: const Icon(Icons.add),
      ),
      body: goalsAsync.when(
        data: (goals) {
          if (goals.isEmpty) {
            return EmptyState(icon: Icons.savings_outlined, message: l10n.financeNoSavingsGoalsYet);
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: goals.length,
            itemBuilder: (context, index) {
              final goal = goals[index];
              final fraction = goal.targetMinor > 0 ? (goal.currentMinor / goal.targetMinor).clamp(0, 1).toDouble() : 0.0;
              final colorScheme = Theme.of(context).colorScheme;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppColors.financeAccent,
                            child: Icon(Icons.savings, color: colorScheme.primary),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              goal.title,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.control),
                        child: LinearProgressIndicator(
                          value: fraction,
                          minHeight: 8,
                          backgroundColor: colorScheme.primaryContainer,
                          valueColor: AlwaysStoppedAnimation(colorScheme.primary),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(l10n.financeOf(formatMinorAsKsh(goal.currentMinor), formatMinorAsKsh(goal.targetMinor))),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.financeCouldNotLoadSavingsGoals,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(savingsGoalsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }
}

class _DebtsTab extends ConsumerWidget {
  const _DebtsTab();

  Future<void> _addDebt(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final nameController = TextEditingController();
    final balanceController = TextEditingController();
    final minPaymentController = TextEditingController();
    var lenderType = 'Fuliza';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.financeNewDebt),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: InputDecoration(labelText: l10n.financeName)),
              DropdownButtonFormField<String>(
                initialValue: lenderType,
                decoration: InputDecoration(labelText: l10n.financeLenderType),
                items: const [
                  DropdownMenuItem(value: 'Fuliza', child: Text('Fuliza')),
                  DropdownMenuItem(value: 'M-Shwari', child: Text('M-Shwari')),
                  DropdownMenuItem(value: 'KCB M-Pesa', child: Text('KCB M-Pesa')),
                  DropdownMenuItem(value: 'Tala', child: Text('Tala')),
                  DropdownMenuItem(value: 'Branch', child: Text('Branch')),
                  DropdownMenuItem(value: 'SACCO loan', child: Text('SACCO loan')),
                  DropdownMenuItem(value: 'bank loan', child: Text('Bank loan')),
                  DropdownMenuItem(value: 'other', child: Text('Other')),
                ],
                onChanged: (value) => setState(() => lenderType = value!),
              ),
              AmountInput(controller: balanceController, label: l10n.financeCurrentBalance),
              AmountInput(controller: minPaymentController, label: l10n.financeMinimumPaymentOptional),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonSave)),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    final balanceMinor = parseAmountMinor(balanceController.text);
    if (balanceMinor == null || nameController.text.trim().isEmpty) return;

    await ref.read(financeRepositoryProvider).createDebt(
          name: nameController.text.trim(),
          lenderType: lenderType,
          direction: 'owed_by_user',
          principalMinor: balanceMinor,
          currentBalanceMinor: balanceMinor,
          minimumPaymentMinor: parseAmountMinor(minPaymentController.text),
        );
    ref.invalidate(debtsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final debtsAsync = ref.watch(debtsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addDebt(context, ref),
        child: const Icon(Icons.add),
      ),
      body: debtsAsync.when(
        data: (debts) {
          if (debts.isEmpty) {
            return EmptyState(icon: Icons.credit_card_outlined, message: l10n.financeNoDebtsYet);
          }
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              ...debts.map((debt) => Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.financeAccent,
                        child: Icon(Icons.credit_card, color: AppColors.statusNegative),
                      ),
                      title: Text(debt.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(debt.direction == 'owed_by_user' ? l10n.financeYouOwe : l10n.financeOwedToYou),
                      trailing: Text(
                        formatMinorAsKsh(debt.currentBalanceMinor),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.statusNegative),
                      ),
                    ),
                  )),
              const SizedBox(height: AppSpacing.sm),
              TextButton.icon(
                onPressed: () => context.push('/finance/debt-payoff'),
                icon: const Icon(Icons.calculate_outlined),
                label: Text(l10n.debtPayoffViewPlan),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.financeCouldNotLoadDebts,
          action: OutlinedButton.icon(
            onPressed: () => ref.invalidate(debtsProvider),
            icon: const Icon(Icons.refresh),
            label: Text(l10n.commonRetry),
          ),
        ),
      ),
    );
  }
}
