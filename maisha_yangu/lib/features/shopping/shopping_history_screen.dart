import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import '../../app/shared_widgets/empty_state.dart';
import 'data/shopping_providers.dart';

/// Shopping History (§22) — completed lists with date, items, amount
/// spent, budget, and the planned-vs-actual difference, all from recorded
/// data.
class ShoppingHistoryScreen extends ConsumerWidget {
  const ShoppingHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final historyAsync = ref.watch(shoppingHistoryProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.shoppingHistoryTitle)),
      body: historyAsync.when(
        data: (entries) {
          if (entries.isEmpty) return EmptyState(icon: Icons.receipt_long_outlined, message: l10n.shoppingNoHistoryYet);
          return ListView.builder(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              final diff = entry.totals.actualMinor - entry.totals.estimatedMinor;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(entry.list.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                          Text('${entry.list.updatedAt.day}/${entry.list.updatedAt.month}/${entry.list.updatedAt.year}', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text('${l10n.shoppingActual}: KES ${(entry.totals.actualMinor / 100).toStringAsFixed(0)}'),
                      Text('${diff >= 0 ? l10n.shoppingOverEstimate : l10n.shoppingUnderEstimate}: KES ${(diff.abs() / 100).toStringAsFixed(0)}'),
                      if (entry.recordedToFinance) Padding(padding: const EdgeInsets.only(top: 4), child: Text(l10n.shoppingSpendingRecorded, style: TextStyle(color: AppColors.secondary))),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: l10n.commonCouldNotLoad,
          action: OutlinedButton.icon(onPressed: () => ref.invalidate(shoppingHistoryProvider), icon: const Icon(Icons.refresh), label: Text(l10n.commonRetry)),
        ),
      ),
    );
  }
}
