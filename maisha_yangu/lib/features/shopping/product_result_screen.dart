import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/shopping_providers.dart';
import 'domain/nutrition_interpretation.dart';
import 'domain/product_provider.dart';

/// Barcode Lookup + Product Details + Nutrition Analysis + Product Health
/// Summary + Product Not Found + Manual Product Entry (§24/§25), combined
/// — they are states of the same "what did we learn about this barcode"
/// screen, not separate pages a user navigates between.
class ProductResultScreen extends ConsumerStatefulWidget {
  const ProductResultScreen({super.key, required this.barcode});
  final String barcode;

  @override
  ConsumerState<ProductResultScreen> createState() => _ProductResultScreenState();
}

class _ProductResultScreenState extends ConsumerState<ProductResultScreen> {
  ProductLookup? _product;
  bool _loading = true;
  bool _notFound = false;

  @override
  void initState() {
    super.initState();
    _lookup();
  }

  Future<void> _lookup() async {
    final result = await ref.read(shoppingRepositoryProvider).lookupProduct(widget.barcode);
    if (!mounted) return;
    setState(() {
      _product = result;
      _notFound = result == null;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shoppingProductDetailsTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notFound
              ? _NotFoundView(barcode: widget.barcode, onSaved: () => setState(() => _notFound = false))
              : _ProductView(product: _product!, barcode: widget.barcode),
    );
  }
}

class _NotFoundView extends ConsumerStatefulWidget {
  const _NotFoundView({required this.barcode, required this.onSaved});
  final String barcode;
  final VoidCallback onSaved;

  @override
  ConsumerState<_NotFoundView> createState() => _NotFoundViewState();
}

class _NotFoundViewState extends ConsumerState<_NotFoundView> {
  final _nameController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        const Icon(Icons.search_off_outlined, size: 56, color: AppColors.textSecondary),
        const SizedBox(height: AppSpacing.sm),
        Text(l10n.shoppingProductNotFound, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
        Text(l10n.shoppingProductNotFoundDesc, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.shoppingBarcodeLabel, style: Theme.of(context).textTheme.labelSmall),
        Text(widget.barcode, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        TextField(controller: _nameController, decoration: InputDecoration(labelText: l10n.shoppingItemName)),
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          onPressed: () async {
            if (_nameController.text.trim().isEmpty) return;
            await ref.read(shoppingRepositoryProvider).saveUserEnteredProduct(widget.barcode, name: _nameController.text.trim());
            widget.onSaved();
          },
          child: Text(l10n.shoppingSaveProduct),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(l10n.shoppingUserEnteredNotice, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary), textAlign: TextAlign.center),
      ],
    );
  }
}

class _ProductView extends ConsumerWidget {
  const _ProductView({required this.product, required this.barcode});
  final ProductLookup product;
  final String barcode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final highlights = interpretNutrition(product.nutrition);
    final incomplete = product.nutrition == null;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (product.imageUrl != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: Image.network(product.imageUrl!, height: 160, fit: BoxFit.contain, errorBuilder: (c, e, s) => const SizedBox.shrink()),
          ),
        const SizedBox(height: AppSpacing.sm),
        Text(product.name ?? l10n.shoppingUnnamedProduct, style: Theme.of(context).textTheme.titleLarge),
        if (product.brand != null) Text(product.brand!, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: AppSpacing.md),
        if (incomplete)
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadius.control)),
            child: Text(l10n.shoppingNutritionIncomplete, style: Theme.of(context).textTheme.bodySmall),
          ),
        if (!incomplete) ...[
          Text(l10n.shoppingNutritionTitle(product.nutrition!.basis == 'per_100g' ? '100g' : '100ml'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: AppSpacing.sm),
          _NutritionTable(facts: product.nutrition!),
          if (highlights.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [for (final h in highlights.where((h) => h.level == NutrientLevel.high || h.level == NutrientLevel.low)) _HighlightChip(highlight: h)],
            ),
          ],
        ],
        if (product.allergens.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(l10n.shoppingAllergens, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          Text(product.allergens.join(', ')),
        ],
        if (product.ingredientsText != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(l10n.shoppingIngredients, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          Text(product.ingredientsText!),
        ],
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: () => _addToList(context, ref, l10n),
          child: Text(l10n.shoppingAddToList),
        ),
      ],
    );
  }

  Future<void> _addToList(BuildContext context, WidgetRef ref, AppLocalizations l10n) async {
    final lists = await ref.read(shoppingListsProvider.future);
    if (!context.mounted) return;
    if (lists.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.shoppingNoListsYet)));
      return;
    }
    final listId = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.shoppingChooseList),
        children: [for (final list in lists) SimpleDialogOption(onPressed: () => Navigator.of(context).pop(list.id), child: Text(list.name))],
      ),
    );
    if (listId == null) return;
    await ref.read(shoppingRepositoryProvider).addItem(listId, name: product.name ?? l10n.shoppingUnnamedProduct, productId: barcode);
    invalidateAllShoppingData(ref, listId: listId);
    if (context.mounted) context.go('/shopping/lists/$listId');
  }
}

class _NutritionTable extends StatelessWidget {
  const _NutritionTable({required this.facts});
  final NutritionFacts facts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rows = <(String, double?, String)>[
      (l10n.shoppingCalories, facts.caloriesKcal, 'kcal'),
      (l10n.shoppingSugar, facts.sugarG, 'g'),
      (l10n.shoppingCarbohydrates, facts.carbohydrateG, 'g'),
      (l10n.shoppingProtein, facts.proteinG, 'g'),
      (l10n.shoppingFat, facts.fatG, 'g'),
      (l10n.shoppingSaturatedFat, facts.saturatedFatG, 'g'),
      (l10n.shoppingSodium, facts.sodiumMg, 'mg'),
      (l10n.shoppingFibre, facts.fibreG, 'g'),
    ];
    return Column(
      children: [
        for (final row in rows.where((r) => r.$2 != null))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [Text(row.$1), Text('${row.$2!.toStringAsFixed(1)} ${row.$3}')],
            ),
          ),
      ],
    );
  }
}

class _HighlightChip extends StatelessWidget {
  const _HighlightChip({required this.highlight});
  final NutritionHighlight highlight;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isHigh = highlight.level == NutrientLevel.high;
    final color = isHigh ? AppColors.statusNegative : AppColors.secondary;
    return Chip(
      backgroundColor: color.withValues(alpha: 0.1),
      label: Text(isHigh ? l10n.shoppingHighNutrient(highlight.label) : l10n.shoppingLowNutrient(highlight.label), style: TextStyle(color: color)),
    );
  }
}
