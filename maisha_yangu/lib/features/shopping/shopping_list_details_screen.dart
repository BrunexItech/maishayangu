import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../core/database/app_database.dart';
import '../finance/data/finance_providers.dart';
import 'data/shopping_providers.dart';

/// Shopping List Details + Shopping Item Details/Edit + Shopping Budget
/// (§19/§20/§21/§22), combined — an interactive item list with inline
/// edit, a budget visualization computed live from the items, and
/// "record spending to Pesa Yangu" which calls Finance's own
/// createTransaction and stores the link so it's never created twice.
class ShoppingListDetailsScreen extends ConsumerWidget {
  const ShoppingListDetailsScreen({super.key, required this.listId});
  final String listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final listAsync = ref.watch(shoppingListProvider(listId));
    final itemsAsync = ref.watch(shoppingItemsProvider(listId));
    final totalsAsync = ref.watch(shoppingTotalsProvider(listId));

    return Scaffold(
      appBar: AppBar(
        title: listAsync.when(data: (l) => Text(l.name), loading: () => const SizedBox.shrink(), error: (e, s) => Text(l10n.shoppingListsTitle)),
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => _showAddItemSheet(context, ref, l10n), child: const Icon(Icons.add)),
      body: itemsAsync.when(
        data: (items) {
          final essential = items.where((i) => i.priority == 'essential' && !i.purchased).toList();
          final other = items.where((i) => !(i.priority == 'essential' && !i.purchased) && !i.purchased).toList();
          final purchased = items.where((i) => i.purchased).toList();
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              totalsAsync.when(
                data: (totals) => listAsync.when(
                  data: (list) => _BudgetCard(totals: totals, budgetMinor: list.budgetMinor, listId: listId),
                  loading: () => const SizedBox.shrink(),
                  error: (e, s) => const SizedBox.shrink(),
                ),
                loading: () => const SizedBox.shrink(),
                error: (e, s) => const SizedBox.shrink(),
              ),
              const SizedBox(height: AppSpacing.md),
              if (essential.isNotEmpty) _ItemSection(title: l10n.shoppingEssentialItems, items: essential, listId: listId),
              if (other.isNotEmpty) _ItemSection(title: l10n.shoppingOtherItems, items: other, listId: listId),
              if (purchased.isNotEmpty) _ItemSection(title: l10n.shoppingPurchasedItems, items: purchased, listId: listId),
              if (items.isEmpty) Padding(padding: const EdgeInsets.all(AppSpacing.lg), child: Text(l10n.shoppingNoItemsYet, textAlign: TextAlign.center)),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text(l10n.commonCouldNotLoad)),
      ),
    );
  }

  void _showAddItemSheet(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final nameController = TextEditingController();
    final quantityController = TextEditingController(text: '1');
    final priceController = TextEditingController();
    var priority = 'important';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => Padding(
          padding: EdgeInsets.only(left: AppSpacing.lg, right: AppSpacing.lg, bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.shoppingAddItem, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              TextField(controller: nameController, decoration: InputDecoration(labelText: l10n.shoppingItemName)),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(child: TextField(controller: quantityController, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.shoppingQuantity))),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: TextField(controller: priceController, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.shoppingExpectedPriceKes))),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  ChoiceChip(label: Text(l10n.shoppingPriorityEssential), selected: priority == 'essential', onSelected: (_) => setState(() => priority = 'essential')),
                  ChoiceChip(label: Text(l10n.shoppingPriorityImportant), selected: priority == 'important', onSelected: (_) => setState(() => priority = 'important')),
                  ChoiceChip(label: Text(l10n.shoppingPriorityOptional), selected: priority == 'optional', onSelected: (_) => setState(() => priority = 'optional')),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () async {
                  if (nameController.text.trim().isEmpty) return;
                  final price = int.tryParse(priceController.text);
                  await ref.read(shoppingRepositoryProvider).addItem(
                        listId,
                        name: nameController.text.trim(),
                        quantity: double.tryParse(quantityController.text) ?? 1,
                        expectedPriceMinor: price != null ? price * 100 : null,
                        priority: priority,
                      );
                  invalidateAllShoppingData(ref, listId: listId);
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: Text(l10n.commonSave),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetCard extends ConsumerWidget {
  const _BudgetCard({required this.totals, required this.budgetMinor, required this.listId});
  final dynamic totals;
  final int? budgetMinor;
  final String listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final estimated = totals.estimatedMinor as int;
    final actual = totals.actualMinor as int;
    final progress = budgetMinor != null && budgetMinor! > 0 ? (actual / budgetMinor!).clamp(0.0, 1.0) : null;
    final overBudget = budgetMinor != null && actual > budgetMinor!;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.shoppingBudgetTitle, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSpacing.sm),
            if (progress != null) ...[
              LinearProgressIndicator(value: progress, backgroundColor: AppColors.border, color: overBudget ? AppColors.statusNegative : AppColors.secondary, borderRadius: BorderRadius.circular(4)),
              const SizedBox(height: AppSpacing.xs),
            ],
            Text('${l10n.shoppingEstimated}: KES ${(estimated / 100).toStringAsFixed(0)}'),
            Text('${l10n.shoppingActual}: KES ${(actual / 100).toStringAsFixed(0)}'),
            if (budgetMinor != null) Text('${l10n.shoppingBudgetTitle}: KES ${(budgetMinor! / 100).toStringAsFixed(0)}'),
            if (overBudget) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(l10n.shoppingOverBudgetWarning, style: TextStyle(color: AppColors.statusNegative)),
            ],
            const SizedBox(height: AppSpacing.sm),
            FutureBuilder(
              future: ref.read(shoppingRepositoryProvider).getPurchaseLink(listId),
              builder: (context, snapshot) {
                final alreadyRecorded = snapshot.data != null;
                return OutlinedButton(
                  onPressed: alreadyRecorded || actual == 0 ? null : () => _recordToFinance(context, ref, l10n, actual),
                  child: Text(alreadyRecorded ? l10n.shoppingSpendingRecorded : l10n.shoppingRecordSpending),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _recordToFinance(BuildContext context, WidgetRef ref, AppLocalizations l10n, int actualMinor) async {
    final accounts = await ref.read(accountsProvider.future);
    if (accounts.isEmpty) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.shoppingNoAccountsYet)));
      return;
    }
    if (!context.mounted) return;
    final accountId = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.shoppingChooseAccount),
        children: [for (final a in accounts) SimpleDialogOption(onPressed: () => Navigator.of(context).pop(a.id), child: Text(a.name))],
      ),
    );
    if (accountId == null) return;
    final list = await ref.read(shoppingRepositoryProvider).getList(listId);
    final txn = await ref.read(financeRepositoryProvider).createTransaction(
          accountId: accountId,
          direction: 'expense',
          amountMinor: actualMinor,
          occurredAt: DateTime.now(),
          counterparty: list.name,
          notes: 'Shopping: ${list.name}',
          source: 'manual',
        );
    await ref.read(shoppingRepositoryProvider).recordPurchaseLink(listId, financeTransactionId: txn.id, amountMinor: actualMinor);
    invalidateAllShoppingData(ref, listId: listId);
  }
}

class _ItemSection extends ConsumerWidget {
  const _ItemSection({required this.title, required this.items, required this.listId});
  final String title;
  final List<ShoppingItem> items;
  final String listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: AppSpacing.sm),
        for (final item in items) _ItemTile(item: item, listId: listId),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }
}

String _priorityLabel(AppLocalizations l10n, String priority) => switch (priority) {
      'essential' => l10n.shoppingPriorityEssential,
      'optional' => l10n.shoppingPriorityOptional,
      _ => l10n.shoppingPriorityImportant,
    };

class _ItemTile extends ConsumerWidget {
  const _ItemTile({required this.item, required this.listId});
  final ShoppingItem item;
  final String listId;

  Color _priorityColor() => switch (item.priority) {
        'essential' => AppColors.statusNegative,
        'optional' => AppColors.textSecondary,
        _ => AppColors.primary,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final expected = item.expectedPriceMinor;
    final exceedsExpected = item.purchased && expected != null && (item.actualPriceMinor ?? 0) > expected;
    return Card(
      child: ListTile(
        leading: Checkbox(
          value: item.purchased,
          onChanged: (v) async {
            await ref.read(shoppingRepositoryProvider).updateItem(item.id, purchased: v, actualPriceMinor: v == true ? (item.actualPriceMinor ?? item.expectedPriceMinor) : null);
            invalidateAllShoppingData(ref, listId: listId);
          },
        ),
        title: Text(item.name, style: TextStyle(decoration: item.purchased ? TextDecoration.lineThrough : null)),
        subtitle: Text('${item.quantity} ${item.unit ?? ''} · ${_priorityLabel(l10n, item.priority)}'.trim()),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 8, height: 8, margin: const EdgeInsets.only(right: 8), decoration: BoxDecoration(color: _priorityColor(), shape: BoxShape.circle)),
            if (exceedsExpected) const Icon(Icons.warning_amber_outlined, color: AppColors.statusNegative, size: 18),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 18),
              onPressed: () async {
                await ref.read(shoppingRepositoryProvider).deleteItem(item.id);
                invalidateAllShoppingData(ref, listId: listId);
              },
            ),
          ],
        ),
      ),
    );
  }
}
