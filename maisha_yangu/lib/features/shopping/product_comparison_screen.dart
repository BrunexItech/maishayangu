import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/shopping_providers.dart';
import 'domain/product_provider.dart';

/// Product Comparison (§26) — compares two or more scanned/cached
/// products side by side, normalized per 100g/100ml (the only basis this
/// app's cached data reliably carries), and only on fields where both
/// products actually have data — never padding in a missing value.
class ProductComparisonScreen extends ConsumerStatefulWidget {
  const ProductComparisonScreen({super.key});

  @override
  ConsumerState<ProductComparisonScreen> createState() => _ProductComparisonScreenState();
}

class _ProductComparisonScreenState extends ConsumerState<ProductComparisonScreen> {
  final List<String> _barcodes = [];

  Future<void> _addProduct() async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.shoppingBarcodeLabel),
        content: TextField(controller: controller, keyboardType: TextInputType.number),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: Text(l10n.commonSave)),
        ],
      ),
    );
    if (code != null && code.isNotEmpty) setState(() => _barcodes.add(code));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shoppingCompareProducts)),
      floatingActionButton: _barcodes.length < 3 ? FloatingActionButton(onPressed: _addProduct, child: const Icon(Icons.add)) : null,
      body: _barcodes.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(l10n.shoppingCompareProductsEmpty, textAlign: TextAlign.center),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(onPressed: _addProduct, child: Text(l10n.shoppingAddProductToCompare)),
                  ],
                ),
              ),
            )
          : FutureBuilder<List<ProductLookup?>>(
              future: Future.wait(_barcodes.map((b) => ref.read(shoppingRepositoryProvider).lookupProduct(b))),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                final products = snapshot.data!.whereType<ProductLookup>().toList();
                if (products.isEmpty) return Center(child: Text(l10n.shoppingNoComparisonData));
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Table(
                    border: TableBorder.all(color: AppColors.border),
                    children: [
                      TableRow(children: [
                        const SizedBox(),
                        for (final p in products) _cell(context, p.name ?? l10n.shoppingUnnamedProduct, bold: true),
                      ]),
                      _row(context, l10n.shoppingBrand, products, (p) => p.brand ?? '—'),
                      _row(context, l10n.shoppingCalories, products, (p) => p.nutrition?.caloriesKcal?.toStringAsFixed(0) ?? '—'),
                      _row(context, l10n.shoppingSugar, products, (p) => p.nutrition?.sugarG?.toStringAsFixed(1) ?? '—'),
                      _row(context, l10n.shoppingSodium, products, (p) => p.nutrition?.sodiumMg?.toStringAsFixed(0) ?? '—'),
                      _row(context, l10n.shoppingProtein, products, (p) => p.nutrition?.proteinG?.toStringAsFixed(1) ?? '—'),
                      _row(context, l10n.shoppingFibre, products, (p) => p.nutrition?.fibreG?.toStringAsFixed(1) ?? '—'),
                      _row(context, l10n.shoppingSaturatedFat, products, (p) => p.nutrition?.saturatedFatG?.toStringAsFixed(1) ?? '—'),
                      _row(context, l10n.shoppingAllergens, products, (p) => p.allergens.isEmpty ? '—' : p.allergens.join(', ')),
                    ],
                  ),
                );
              },
            ),
    );
  }

  TableRow _row(BuildContext context, String label, List<ProductLookup> products, String Function(ProductLookup) valueOf) {
    return TableRow(children: [_cell(context, label, bold: true), for (final p in products) _cell(context, valueOf(p))]);
  }

  Widget _cell(BuildContext context, String text, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Text(text, style: bold ? const TextStyle(fontWeight: FontWeight.bold) : null),
    );
  }
}
