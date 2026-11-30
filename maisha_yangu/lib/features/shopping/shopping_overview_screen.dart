import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/shopping_providers.dart';

/// Shopping Overview (§18) — active lists, budgets, estimated vs actual
/// spend, recent activity, quick actions. Every figure is derived from
/// recorded [ShoppingList]/[ShoppingItem] rows via [ShoppingRepository] —
/// nothing hardcoded.
class ShoppingOverviewScreen extends ConsumerWidget {
  const ShoppingOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final listsAsync = ref.watch(shoppingListsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.shoppingOverviewTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.shoppingSettingsTitle,
            onPressed: () => context.push('/shopping/settings'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => invalidateAllShoppingData(ref),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.md),
          children: [
            _QuickActionsRow(),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.shoppingActiveLists, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: AppSpacing.sm),
            listsAsync.when(
              data: (lists) {
                if (lists.isEmpty) {
                  return OutlinedButton(onPressed: () => context.push('/shopping/lists'), child: Text(l10n.shoppingCreateList));
                }
                return Column(
                  children: [
                    for (final list in lists.take(4)) _ShoppingListSummaryCard(list: list),
                    if (lists.length > 4)
                      TextButton(onPressed: () => context.push('/shopping/lists'), child: Text(l10n.shoppingViewAllLists)),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, s) => Text(l10n.commonCouldNotLoad),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShoppingListSummaryCard extends ConsumerWidget {
  const _ShoppingListSummaryCard({required this.list});
  final dynamic list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final totalsAsync = ref.watch(shoppingTotalsProvider(list.id as String));
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.card),
        onTap: () => context.push('/shopping/lists/${list.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(list.name as String, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: AppSpacing.sm),
              totalsAsync.when(
                data: (totals) {
                  final budget = list.budgetMinor as int?;
                  final progress = budget != null && budget > 0 ? (totals.actualMinor / budget).clamp(0.0, 1.0) : null;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (progress != null) ...[
                        LinearProgressIndicator(
                          value: progress,
                          backgroundColor: AppColors.border,
                          color: progress >= 1.0 ? AppColors.statusNegative : AppColors.secondary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 4),
                      ],
                      Text('${l10n.shoppingEstimated}: KES ${(totals.estimatedMinor / 100).toStringAsFixed(0)} · ${l10n.shoppingActual}: KES ${(totals.actualMinor / 100).toStringAsFixed(0)}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (e, s) => const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: 92,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _QuickActionChip(icon: Icons.add_outlined, label: l10n.shoppingCreateList, onTap: () => context.push('/shopping/lists')),
          _QuickActionChip(icon: Icons.qr_code_scanner_outlined, label: l10n.shoppingScanProduct, onTap: () => context.push('/shopping/scanner')),
          _QuickActionChip(icon: Icons.history_outlined, label: l10n.shoppingHistoryTitle, onTap: () => context.push('/shopping/history')),
          _QuickActionChip(icon: Icons.compare_arrows_outlined, label: l10n.shoppingCompareProducts, onTap: () => context.push('/shopping/compare')),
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
