import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/design_system/tokens.dart';
import '../../app/localization/app_localizations.dart';
import 'data/nutrition_providers.dart';
import 'data/nutrition_repository.dart';

/// §9.2 — log what was eaten in the user's own words. No calorie entry
/// field exists anywhere on this screen; see nutrition_repository.dart.
class AddMealScreen extends ConsumerStatefulWidget {
  const AddMealScreen({super.key});

  @override
  ConsumerState<AddMealScreen> createState() => _AddMealScreenState();
}

class _AddMealScreenState extends ConsumerState<AddMealScreen> {
  final _notesController = TextEditingController();
  final List<_ItemDraft> _items = [];
  String _mealType = 'lunch';
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _notesController.dispose();
    for (final item in _items) {
      item.portionController.dispose();
    }
    super.dispose();
  }

  Future<void> _addItem() async {
    final selection = await showDialog<_FoodSelection>(
      context: context,
      builder: (context) => const _FoodPickerDialog(),
    );
    if (selection == null) return;
    setState(() => _items.add(_ItemDraft(selection: selection)));
  }

  void _removeItem(int index) {
    setState(() => _items.removeAt(index).portionController.dispose());
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (_items.isEmpty) {
      setState(() => _errorMessage = l10n.nutritionAtLeastOneItem);
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      await ref.read(nutritionRepositoryProvider).createMeal(
            mealType: _mealType,
            occurredAt: DateTime.now(),
            notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
            items: _items
                .map((item) => MealItemDraft(
                      foodItemId: item.selection.foodItemId,
                      displayName: item.selection.displayName,
                      freeTextDescription: item.selection.freeTextDescription,
                      portionDescription: item.portionController.text.trim().isEmpty
                          ? null
                          : item.portionController.text.trim(),
                    ))
                .toList(),
          );
      ref.invalidate(mealsListProvider);
      if (mounted) context.pop();
    } catch (e) {
      setState(() => _errorMessage = l10n.nutritionCouldNotSave);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mealTypes = <String, String>{
      'breakfast': l10n.nutritionMealBreakfast,
      'lunch': l10n.nutritionMealLunch,
      'supper': l10n.nutritionMealSupper,
      'snack': l10n.nutritionMealSnack,
      'custom': l10n.nutritionMealCustom,
    };

    return Scaffold(
      appBar: AppBar(title: Text(l10n.nutritionAddMealTitle)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
            child: Text(
              l10n.nutritionEstimateNotice,
              style: Theme.of(context).textTheme.labelSmall,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<String>(
            initialValue: _mealType,
            decoration: InputDecoration(labelText: l10n.nutritionMealType),
            items: mealTypes.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
            onChanged: (value) => setState(() => _mealType = value ?? _mealType),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.nutritionItems, style: Theme.of(context).textTheme.titleMedium),
              TextButton.icon(onPressed: _addItem, icon: const Icon(Icons.add), label: Text(l10n.nutritionAddItem)),
            ],
          ),
          for (var i = 0; i < _items.length; i++)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_items[i].selection.label, style: Theme.of(context).textTheme.bodyLarge),
                          TextField(
                            controller: _items[i].portionController,
                            decoration: InputDecoration(hintText: l10n.nutritionPortionHint, isDense: true),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: l10n.nutritionRemoveItem,
                      onPressed: () => _removeItem(i),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _notesController,
            decoration: InputDecoration(labelText: l10n.nutritionNotes),
            maxLines: 2,
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            onPressed: _isSubmitting ? null : _submit,
            child: _isSubmitting
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(l10n.commonSave),
          ),
        ],
      ),
    );
  }
}

class _ItemDraft {
  _ItemDraft({required this.selection});
  final _FoodSelection selection;
  final TextEditingController portionController = TextEditingController();
}

/// What the picker hands back: either a matched food item or free text —
/// never both. [label] is what the item row displays.
class _FoodSelection {
  _FoodSelection.food(this.foodItemId, this.displayName) : freeTextDescription = null;
  _FoodSelection.freeText(this.freeTextDescription)
      : foodItemId = null,
        displayName = null;

  final String? foodItemId;
  final String? displayName;
  final String? freeTextDescription;

  String get label => displayName ?? freeTextDescription ?? '';
}

class _FoodPickerDialog extends ConsumerStatefulWidget {
  const _FoodPickerDialog();

  @override
  ConsumerState<_FoodPickerDialog> createState() => _FoodPickerDialogState();
}

class _FoodPickerDialogState extends ConsumerState<_FoodPickerDialog> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final resultsAsync = ref.watch(foodSearchProvider(_query));

    return AlertDialog(
      title: Text(l10n.nutritionAddItem),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(labelText: l10n.nutritionSearchFood),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: AppSpacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240),
              child: resultsAsync.when(
                data: (foods) => ListView(
                  shrinkWrap: true,
                  children: [
                    for (final food in foods)
                      ListTile(
                        title: Text(food.name),
                        onTap: () => Navigator.of(context).pop(_FoodSelection.food(food.id, food.name)),
                      ),
                    if (_query.trim().isNotEmpty)
                      ListTile(
                        leading: const Icon(Icons.edit_outlined),
                        title: Text(l10n.nutritionUseAsTyped(_query.trim())),
                        onTap: () => Navigator.of(context).pop(_FoodSelection.freeText(_query.trim())),
                      ),
                  ],
                ),
                loading: () => const Center(child: Padding(padding: EdgeInsets.all(AppSpacing.md), child: CircularProgressIndicator())),
                error: (error, stackTrace) => const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.commonCancel)),
      ],
    );
  }
}
