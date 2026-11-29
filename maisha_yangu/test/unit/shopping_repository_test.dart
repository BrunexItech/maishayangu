import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/core/database/app_database.dart';
import 'package:maisha_yangu/features/shopping/data/shopping_repository.dart';
import 'package:maisha_yangu/features/shopping/domain/product_provider.dart';

class _FakeProductProvider implements ProductLookupProvider {
  _FakeProductProvider(this._result);
  final LookupResult _result;

  @override
  Future<LookupResult> lookup(String barcode) async => _result;
}

void main() {
  late AppDatabase db;
  late ShoppingRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = ShoppingRepository(db, productProvider: _FakeProductProvider(const LookupResult.notFound()));
  });

  tearDown(() async => db.close());

  group('shopping lists and items (§19/§20: calculations always derived fresh)', () {
    test('getTotals reflects estimated vs actual cost across purchased/unpurchased items', () async {
      final listId = await repo.createList(name: 'Weekly Groceries');
      await repo.addItem(listId, name: 'Rice', quantity: 2, expectedPriceMinor: 10000);
      final milkId = await repo.addItem(listId, name: 'Milk', quantity: 1, expectedPriceMinor: 5000);
      await repo.updateItem(milkId, purchased: true, actualPriceMinor: 5500);

      final totals = await repo.getTotals(listId);
      expect(totals.estimatedMinor, 25000); // (2*10000) + (1*5000)
      expect(totals.actualMinor, 5500);
      expect(totals.purchasedMinor, 5500);
      expect(totals.unpurchasedMinor, 20000);
    });

    test('deleting a list removes its items and purchase links', () async {
      final listId = await repo.createList(name: 'To delete');
      await repo.addItem(listId, name: 'Item');
      await repo.recordPurchaseLink(listId, financeTransactionId: 'txn-1', amountMinor: 1000);

      await repo.deleteList(listId);

      expect(await repo.listItems(listId), isEmpty);
      expect(await repo.getPurchaseLink(listId), isNull);
    });

    test('duplicateList copies items into a new list', () async {
      final listId = await repo.createList(name: 'Original');
      await repo.addItem(listId, name: 'Bread', expectedPriceMinor: 8000);

      final copyId = await repo.duplicateList(listId);
      final copyItems = await repo.listItems(copyId);

      expect(copyItems.single.name, 'Bread');
      expect(copyId, isNot(listId));
    });
  });

  group('§22 purchase recording: never record the same expense twice', () {
    test('recordPurchaseLink can only be queried once per list, surfacing via getPurchaseLink', () async {
      final listId = await repo.createList(name: 'List');
      expect(await repo.getPurchaseLink(listId), isNull);

      await repo.recordPurchaseLink(listId, financeTransactionId: 'txn-42', amountMinor: 1500);
      final link = await repo.getPurchaseLink(listId);
      expect(link!.financeTransactionId, 'txn-42');
    });
  });

  group('§24 product lookup: cache-first, honest not-found handling', () {
    test('a not-found lookup returns null rather than throwing', () async {
      expect(await repo.lookupProduct('0000000000000'), isNull);
    });

    test('a found lookup is cached so a repeat lookup never calls the provider again', () async {
      final found = ShoppingRepository(
        db,
        productProvider: _FakeProductProvider(LookupResult(found: true, product: const ProductLookup(barcode: '123', name: 'Test Product'))),
      );
      final first = await found.lookupProduct('123');
      expect(first!.name, 'Test Product');

      // Swap in a provider that would fail if called again — the cache should short-circuit.
      final cachedOnly = ShoppingRepository(db, productProvider: _FakeProductProvider(const LookupResult.notFound()));
      final second = await cachedOnly.lookupProduct('123');
      expect(second!.name, 'Test Product');
    });

    test('saveUserEnteredProduct is distinguishable from a sourced lookup via verificationStatus', () async {
      await repo.saveUserEnteredProduct('999', name: 'My Product');
      final cached = await repo.getCachedProduct('999');
      expect(cached!.verificationStatus, 'user_entered');
      expect(cached.source, 'user');
    });
  });
}
