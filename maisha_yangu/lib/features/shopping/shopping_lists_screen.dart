import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/shopping_providers.dart';

const _kShoppingCategories = ['groceries', 'fruits_vegetables', 'meat_fish', 'household', 'personal_care', 'clothing', 'electronics', 'home_kitchen', 'stationery', 'baby_family', 'pharmacy_health', 'other'];

/// Shopping Lists + Create Shopping List (§19), combined via a create
/// sheet rather than a dedicated screen.
class ShoppingListsScreen extends ConsumerWidget {
  const ShoppingListsScreen({super.key});

  String _categoryLabel(AppLocalizations l10n, String? key) => switch (key) {
        'groceries' => l10n.shoppingCategoryGroceries,
        'fruits_vegetables' => l10n.shoppingCategoryFruitsVegetables,
        'meat_fish' => l10n.shoppingCategoryMeatFish,
        'household' => l10n.shoppingCategoryHousehold,
        'personal_care' => l10n.shoppingCategoryPersonalCare,
        'clothing' => l10n.shoppingCategoryClothing,
        'electronics' => l10n.shoppingCategoryElectronics,
        'home_kitchen' => l10n.shoppingCategoryHomeKitchen,
        'stationery' => l10n.shoppingCategoryStationery,
        'baby_family' => l10n.shoppingCategoryBabyFamily,
        'pharmacy_health' => l10n.shoppingCategoryPharmacyHealth,
        _ => l10n.shoppingCategoryOther,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final listsAsync = ref.watch(shoppingListsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.shoppingListsTitle)),
      floatingActionButton: FloatingActionButton(onPressed: () => _showCreateSheet(context, ref, l10n), child: const Icon(Icons.add)),
      body: listsAsync.when(
        data: (lists) {
          if (lists.isEmpty) {
            return EmptyState(
              icon: Icons.list_alt_outlined,
              message: l10n.shoppingNoListsYet,
              action: FilledButton(onPressed: () => _showCreateSheet(context, ref, l10n), child: Text(l10n.shoppingCreateList)),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: lists.length,
            itemBuilder: (context, index) {
              final list = lists[index];
              return Card(
                child: ListTile(
                  title: Text(list.name),
                  subtitle: list.category != null ? Text(_categoryLabel(l10n, list.category)) : null,
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) async {
                      final repo = ref.read(shoppingRepositoryProvider);
                      if (action == 'duplicate') {
                        await repo.duplicateList(list.id);
                      } else if (action == 'delete') {
                        await repo.deleteList(list.id);
                      }
                      invalidateAllShoppingData(ref);
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(value: 'duplicate', child: Text(l10n.fitnessDuplicate)),
                      PopupMenuItem(value: 'delete', child: Text(l10n.commonDelete)),
                    ],
                  ),
                  onTap: () => context.push('/shopping/lists/${list.id}'),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.commonCouldNotLoad,
          action: OutlinedButton.icon(onPressed: () => ref.invalidate(shoppingListsProvider), icon: const Icon(Icons.refresh), label: Text(l10n.commonRetry)),
        ),
      ),
    );
  }

  void _showCreateSheet(BuildContext context, WidgetRef ref, AppLocalizations l10n) {
    final nameController = TextEditingController();
    final budgetController = TextEditingController();
    String? category;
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
              Text(l10n.shoppingCreateList, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.md),
              TextField(controller: nameController, decoration: InputDecoration(labelText: l10n.shoppingListName)),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                children: [
                  for (final key in _kShoppingCategories)
                    ChoiceChip(label: Text(_categoryLabel(l10n, key)), selected: category == key, onSelected: (_) => setState(() => category = key)),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(controller: budgetController, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: l10n.shoppingBudgetKes)),
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                onPressed: () async {
                  if (nameController.text.trim().isEmpty) return;
                  final budgetKes = int.tryParse(budgetController.text);
                  await ref.read(shoppingRepositoryProvider).createList(
                        name: nameController.text.trim(),
                        category: category,
                        budgetMinor: budgetKes != null ? budgetKes * 100 : null,
                      );
                  invalidateAllShoppingData(ref);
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
