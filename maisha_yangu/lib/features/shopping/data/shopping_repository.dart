import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/app_database.dart';
import '../domain/open_food_facts_provider.dart';
import '../domain/product_provider.dart';

const _uuid = Uuid();

/// Entirely local (lists, items, purchase links) plus one external call
/// (barcode lookup, via [ProductLookupProvider], cached into [ProductCache]
/// afterwards so a repeat scan of the same barcode never re-hits the
/// network). Finance integration (§30) happens through [FinanceRepository]
/// from the screen layer, not from here, to avoid this repository knowing
/// about Finance's API shape — [recordPurchaseLink] only stores the
/// resulting server-side transaction id for duplicate-prevention.
class ShoppingRepository {
  ShoppingRepository(this._db, {ProductLookupProvider? productProvider}) : _productProvider = productProvider ?? OpenFoodFactsProvider();
  final AppDatabase _db;
  final ProductLookupProvider _productProvider;

  // --- Shopping lists ---

  Future<String> createList({required String name, String? category, int? budgetMinor, DateTime? shoppingDate, String? notes}) async {
    final id = _uuid.v4();
    await _db.into(_db.shoppingLists).insert(
          ShoppingListsCompanion.insert(
            id: id,
            name: name,
            category: Value(category),
            budgetMinor: Value(budgetMinor),
            shoppingDate: Value(shoppingDate),
            notes: Value(notes),
          ),
        );
    return id;
  }

  Future<void> updateList(String id, {String? name, String? category, int? budgetMinor, DateTime? shoppingDate, String? notes, String? status}) {
    return (_db.update(_db.shoppingLists)..where((t) => t.id.equals(id))).write(
      ShoppingListsCompanion(
        name: name != null ? Value(name) : const Value.absent(),
        category: category != null ? Value(category) : const Value.absent(),
        budgetMinor: budgetMinor != null ? Value(budgetMinor) : const Value.absent(),
        shoppingDate: shoppingDate != null ? Value(shoppingDate) : const Value.absent(),
        notes: notes != null ? Value(notes) : const Value.absent(),
        status: status != null ? Value(status) : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<String> duplicateList(String id) async {
    final list = await (_db.select(_db.shoppingLists)..where((t) => t.id.equals(id))).getSingle();
    final newId = await createList(name: '${list.name} (copy)', category: list.category, budgetMinor: list.budgetMinor);
    final items = await listItems(id);
    for (final item in items) {
      await addItem(newId, name: item.name, quantity: item.quantity, unit: item.unit, expectedPriceMinor: item.expectedPriceMinor, category: item.category, priority: item.priority);
    }
    return newId;
  }

  Future<void> deleteList(String id) async {
    await (_db.delete(_db.shoppingItems)..where((t) => t.listId.equals(id))).go();
    await (_db.delete(_db.shoppingPurchaseLinks)..where((t) => t.listId.equals(id))).go();
    await (_db.delete(_db.shoppingLists)..where((t) => t.id.equals(id))).go();
  }

  Future<List<ShoppingList>> listLists({bool activeOnly = true}) {
    final query = _db.select(_db.shoppingLists);
    if (activeOnly) query.where((t) => t.status.equals('active'));
    query.orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
    return query.get();
  }

  Future<ShoppingList> getList(String id) {
    return (_db.select(_db.shoppingLists)..where((t) => t.id.equals(id))).getSingle();
  }

  // --- Shopping items ---

  Future<String> addItem(
    String listId, {
    required String name,
    double quantity = 1,
    String? unit,
    int? expectedPriceMinor,
    int? actualPriceMinor,
    String? category,
    String priority = 'important',
    String? productId,
    String? notes,
  }) async {
    final id = _uuid.v4();
    await _db.into(_db.shoppingItems).insert(
          ShoppingItemsCompanion.insert(
            id: id,
            listId: listId,
            name: name,
            quantity: Value(quantity),
            unit: Value(unit),
            expectedPriceMinor: Value(expectedPriceMinor),
            actualPriceMinor: Value(actualPriceMinor),
            category: Value(category),
            priority: Value(priority),
            productId: Value(productId),
            notes: Value(notes),
          ),
        );
    return id;
  }

  Future<void> updateItem(
    String id, {
    String? name,
    double? quantity,
    String? unit,
    int? expectedPriceMinor,
    int? actualPriceMinor,
    String? category,
    String? priority,
    bool? purchased,
    String? notes,
  }) {
    return (_db.update(_db.shoppingItems)..where((t) => t.id.equals(id))).write(
      ShoppingItemsCompanion(
        name: name != null ? Value(name) : const Value.absent(),
        quantity: quantity != null ? Value(quantity) : const Value.absent(),
        unit: unit != null ? Value(unit) : const Value.absent(),
        expectedPriceMinor: expectedPriceMinor != null ? Value(expectedPriceMinor) : const Value.absent(),
        actualPriceMinor: actualPriceMinor != null ? Value(actualPriceMinor) : const Value.absent(),
        category: category != null ? Value(category) : const Value.absent(),
        priority: priority != null ? Value(priority) : const Value.absent(),
        purchased: purchased != null ? Value(purchased) : const Value.absent(),
        notes: notes != null ? Value(notes) : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteItem(String id) {
    return (_db.delete(_db.shoppingItems)..where((t) => t.id.equals(id))).go();
  }

  Future<List<ShoppingItem>> listItems(String listId) {
    return (_db.select(_db.shoppingItems)
          ..where((t) => t.listId.equals(listId))
          ..orderBy([(t) => OrderingTerm.asc(t.purchased), (t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  /// §20 shopping calculations — always derived fresh from item rows,
  /// never a stored/cached total that could drift out of sync.
  Future<ShoppingListTotals> getTotals(String listId) async {
    final items = await listItems(listId);
    var estimated = 0;
    var actual = 0;
    var purchasedTotal = 0;
    var unpurchasedTotal = 0;
    for (final item in items) {
      final expected = (item.expectedPriceMinor ?? 0) * item.quantity;
      estimated += expected.round();
      if (item.purchased) {
        final spent = (item.actualPriceMinor ?? item.expectedPriceMinor ?? 0) * item.quantity;
        actual += spent.round();
        purchasedTotal += spent.round();
      } else {
        unpurchasedTotal += expected.round();
      }
    }
    return ShoppingListTotals(estimatedMinor: estimated, actualMinor: actual, purchasedMinor: purchasedTotal, unpurchasedMinor: unpurchasedTotal);
  }

  // --- Barcode / product lookup ---

  Future<ProductCacheData?> getCachedProduct(String barcode) {
    return (_db.select(_db.productCache)..where((t) => t.barcode.equals(barcode))).getSingleOrNull();
  }

  Future<ProductLookup?> lookupProduct(String barcode) async {
    final cached = await getCachedProduct(barcode);
    if (cached != null) return _fromCache(cached);

    final result = await _productProvider.lookup(barcode);
    if (!result.found || result.product == null) return null;
    final product = result.product!;
    await _db.into(_db.productCache).insertOnConflictUpdate(
          ProductCacheCompanion.insert(
            barcode: barcode,
            name: Value(product.name),
            brand: Value(product.brand),
            category: Value(product.category),
            imageUrl: Value(product.imageUrl),
            ingredientsText: Value(product.ingredientsText),
            nutritionJson: Value(product.nutrition != null ? jsonEncode(_nutritionToJson(product.nutrition!)) : null),
            servingSize: Value(product.servingSize),
            allergensJson: Value(jsonEncode(product.allergens)),
            source: const Value('off'),
            verificationStatus: const Value('verified'),
          ),
        );
    return product;
  }

  Future<void> saveUserEnteredProduct(String barcode, {required String name, String? brand, String? category}) async {
    await _db.into(_db.productCache).insertOnConflictUpdate(
          ProductCacheCompanion.insert(
            barcode: barcode,
            name: Value(name),
            brand: Value(brand),
            category: Value(category),
            source: const Value('user'),
            verificationStatus: const Value('user_entered'),
          ),
        );
  }

  ProductLookup _fromCache(ProductCacheData row) {
    return ProductLookup(
      barcode: row.barcode,
      name: row.name,
      brand: row.brand,
      category: row.category,
      imageUrl: row.imageUrl,
      ingredientsText: row.ingredientsText,
      servingSize: row.servingSize,
      allergens: (jsonDecode(row.allergensJson) as List<dynamic>).cast<String>(),
      nutrition: row.nutritionJson != null ? _nutritionFromJson(jsonDecode(row.nutritionJson!) as Map<String, dynamic>) : null,
    );
  }

  Map<String, dynamic> _nutritionToJson(NutritionFacts n) => {
        'basis': n.basis,
        'caloriesKcal': n.caloriesKcal,
        'sugarG': n.sugarG,
        'carbohydrateG': n.carbohydrateG,
        'proteinG': n.proteinG,
        'fatG': n.fatG,
        'saturatedFatG': n.saturatedFatG,
        'transFatG': n.transFatG,
        'sodiumMg': n.sodiumMg,
        'fibreG': n.fibreG,
      };

  NutritionFacts _nutritionFromJson(Map<String, dynamic> json) => NutritionFacts(
        basis: json['basis'] as String? ?? 'per_100g',
        caloriesKcal: (json['caloriesKcal'] as num?)?.toDouble(),
        sugarG: (json['sugarG'] as num?)?.toDouble(),
        carbohydrateG: (json['carbohydrateG'] as num?)?.toDouble(),
        proteinG: (json['proteinG'] as num?)?.toDouble(),
        fatG: (json['fatG'] as num?)?.toDouble(),
        saturatedFatG: (json['saturatedFatG'] as num?)?.toDouble(),
        transFatG: (json['transFatG'] as num?)?.toDouble(),
        sodiumMg: (json['sodiumMg'] as num?)?.toDouble(),
        fibreG: (json['fibreG'] as num?)?.toDouble(),
      );

  // --- Purchase recording / Finance link ---

  Future<ShoppingPurchaseLink?> getPurchaseLink(String listId) {
    return (_db.select(_db.shoppingPurchaseLinks)..where((t) => t.listId.equals(listId))).getSingleOrNull();
  }

  /// §22 "the user should not have to record the same expense twice" —
  /// call this only once per list, after the screen layer creates the
  /// Finance transaction; a second call for the same list is the screen's
  /// own bug, but this stays append-only rather than silently overwriting.
  Future<void> recordPurchaseLink(String listId, {required String financeTransactionId, required int amountMinor}) {
    return _db.into(_db.shoppingPurchaseLinks).insert(
          ShoppingPurchaseLinksCompanion.insert(id: _uuid.v4(), listId: listId, financeTransactionId: financeTransactionId, amountMinor: amountMinor),
        );
  }

  Future<List<ShoppingHistoryEntry>> getHistory() async {
    final completedLists = await (_db.select(_db.shoppingLists)..where((t) => t.status.equals('completed'))).get();
    final entries = <ShoppingHistoryEntry>[];
    for (final list in completedLists) {
      final totals = await getTotals(list.id);
      final link = await getPurchaseLink(list.id);
      entries.add(ShoppingHistoryEntry(list: list, totals: totals, recordedToFinance: link != null));
    }
    entries.sort((a, b) => b.list.updatedAt.compareTo(a.list.updatedAt));
    return entries;
  }
}

class ShoppingListTotals {
  const ShoppingListTotals({required this.estimatedMinor, required this.actualMinor, required this.purchasedMinor, required this.unpurchasedMinor});
  final int estimatedMinor;
  final int actualMinor;
  final int purchasedMinor;
  final int unpurchasedMinor;
}

class ShoppingHistoryEntry {
  const ShoppingHistoryEntry({required this.list, required this.totals, required this.recordedToFinance});
  final ShoppingList list;
  final ShoppingListTotals totals;
  final bool recordedToFinance;
}
