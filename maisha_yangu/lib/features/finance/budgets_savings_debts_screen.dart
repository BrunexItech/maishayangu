import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/shared_widgets/amount_input.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/finance_providers.dart';
import 'data/finance_repository.dart';

/// §5.5 budgets, §5.7 savings goals, §5.8 debts — grouped into one screen
/// with tabs to keep navigation simple; each tab is a real, independently
/// wired list + add flow against the backend.
class BudgetsSavingsDebtsScreen extends StatelessWidget {
  const BudgetsSavingsDebtsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Budgets, savings & debts'),
          bottom: const TabBar(tabs: [Tab(text: 'Budgets'), Tab(text: 'Savings'), Tab(text: 'Debts')]),
        ),
        body: const TabBarView(children: [_BudgetsTab(), _SavingsTab(), _DebtsTab()]),
      ),
    );
  }
}

class _BudgetsTab extends ConsumerWidget {
  const _BudgetsTab();

  Future<void> _addBudget(BuildContext context, WidgetRef ref) async {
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
          title: const Text('New budget'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: categoryId,
                decoration: const InputDecoration(labelText: 'Category'),
                items: expenseCategories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                onChanged: (value) => setState(() => categoryId = value!),
              ),
              DropdownButtonFormField<String>(
                initialValue: periodType,
                decoration: const InputDecoration(labelText: 'Period'),
                items: const [
                  DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                  DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                  DropdownMenuItem(value: 'pay_cycle', child: Text('Pay-cycle')),
                ],
                onChanged: (value) => setState(() => periodType = value!),
              ),
              AmountInput(controller: amountController, label: 'Budget amount'),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Save')),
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
    final budgetsAsync = ref.watch(budgetsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addBudget(context, ref),
        child: const Icon(Icons.add),
      ),
      body: budgetsAsync.when(
        data: (budgets) {
          if (budgets.isEmpty) {
            return const EmptyState(
              icon: Icons.pie_chart_outline,
              message: 'No budgets yet. Budgets are estimates based on recorded data, not hard limits.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: budgets.length,
            itemBuilder: (context, index) => Card(
              child: ListTile(
                title: Text(formatMinorAsKsh(budgets[index].amountMinor)),
                subtitle: Text(budgets[index].periodType),
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(child: Text('Could not load budgets.')),
      ),
    );
  }
}

class _SavingsTab extends ConsumerWidget {
  const _SavingsTab();

  Future<void> _addSavingsGoal(BuildContext context, WidgetRef ref) async {
    final titleController = TextEditingController();
    final targetController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New savings goal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Title')),
            AmountInput(controller: targetController, label: 'Target'),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Save')),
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
    final goalsAsync = ref.watch(savingsGoalsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addSavingsGoal(context, ref),
        child: const Icon(Icons.add),
      ),
      body: goalsAsync.when(
        data: (goals) {
          if (goals.isEmpty) {
            return const EmptyState(icon: Icons.savings_outlined, message: 'No savings goals yet.');
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: goals.length,
            itemBuilder: (context, index) {
              final goal = goals[index];
              final fraction = goal.targetMinor > 0 ? (goal.currentMinor / goal.targetMinor).clamp(0, 1).toDouble() : 0.0;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(goal.title, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xs),
                      LinearProgressIndicator(value: fraction),
                      Text('${formatMinorAsKsh(goal.currentMinor)} of ${formatMinorAsKsh(goal.targetMinor)}'),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(child: Text('Could not load savings goals.')),
      ),
    );
  }
}

class _DebtsTab extends ConsumerWidget {
  const _DebtsTab();

  Future<void> _addDebt(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    final balanceController = TextEditingController();
    final minPaymentController = TextEditingController();
    var lenderType = 'Fuliza';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('New debt'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Name')),
              DropdownButtonFormField<String>(
                initialValue: lenderType,
                decoration: const InputDecoration(labelText: 'Lender type'),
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
              AmountInput(controller: balanceController, label: 'Current balance'),
              AmountInput(controller: minPaymentController, label: 'Minimum payment (optional)'),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Save')),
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
    final debtsAsync = ref.watch(debtsProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addDebt(context, ref),
        child: const Icon(Icons.add),
      ),
      body: debtsAsync.when(
        data: (debts) {
          if (debts.isEmpty) {
            return const EmptyState(
              icon: Icons.credit_card_outlined,
              message: 'No debts tracked yet — this covers mobile loans, SACCO loans and money owed to friends and family.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: debts.length,
            itemBuilder: (context, index) => Card(
              child: ListTile(
                title: Text(debts[index].name),
                subtitle: Text(debts[index].direction == 'owed_by_user' ? 'You owe' : 'Owed to you'),
                trailing: Text(formatMinorAsKsh(debts[index].currentBalanceMinor)),
              ),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => const Center(child: Text('Could not load debts.')),
      ),
    );
  }
}
