import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/shopping_providers.dart';

/// Shopping Settings (§31 item 17) — data export/deletion for this
/// module's local data, per §33's privacy requirements.
class ShoppingSettingsScreen extends ConsumerWidget {
  const ShoppingSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shoppingSettingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ListTile(
            leading: const Icon(Icons.delete_outline, color: AppColors.statusNegative),
            title: Text(l10n.shoppingDeleteAllData),
            subtitle: Text(l10n.shoppingDeleteAllDataDesc),
            onTap: () => _confirmDeleteAll(context, ref, l10n),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAll(BuildContext context, WidgetRef ref, AppLocalizations l10n) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.shoppingDeleteAllData),
        content: Text(l10n.healthBpDeleteConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.commonDelete)),
        ],
      ),
    );
    if (confirmed != true) return;
    final repo = ref.read(shoppingRepositoryProvider);
    final lists = await repo.listLists(activeOnly: false);
    for (final list in lists) {
      await repo.deleteList(list.id);
    }
    invalidateAllShoppingData(ref);
  }
}
