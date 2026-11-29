import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_providers.dart';
import '../../finance/data/finance_providers.dart';
import 'shopping_repository.dart';

final shoppingRepositoryProvider = Provider<ShoppingRepository>(
  (ref) => ShoppingRepository(ref.watch(appDatabaseProvider)),
);

final shoppingListsProvider = FutureProvider.autoDispose<List<ShoppingList>>(
  (ref) => ref.watch(shoppingRepositoryProvider).listLists(),
);

final shoppingListProvider = FutureProvider.autoDispose.family<ShoppingList, String>(
  (ref, id) => ref.watch(shoppingRepositoryProvider).getList(id),
);

final shoppingItemsProvider = FutureProvider.autoDispose.family<List<ShoppingItem>, String>(
  (ref, listId) => ref.watch(shoppingRepositoryProvider).listItems(listId),
);

final shoppingTotalsProvider = FutureProvider.autoDispose.family<ShoppingListTotals, String>(
  (ref, listId) => ref.watch(shoppingRepositoryProvider).getTotals(listId),
);

final shoppingHistoryProvider = FutureProvider.autoDispose<List<ShoppingHistoryEntry>>(
  (ref) => ref.watch(shoppingRepositoryProvider).getHistory(),
);

void invalidateAllShoppingData(WidgetRef ref, {String? listId}) {
  ref.invalidate(shoppingListsProvider);
  ref.invalidate(shoppingHistoryProvider);
  if (listId != null) {
    ref.invalidate(shoppingItemsProvider(listId));
    ref.invalidate(shoppingTotalsProvider(listId));
    ref.invalidate(shoppingListProvider(listId));
  }
  // Finance totals can change once a purchase is recorded there too.
  ref.invalidate(budgetsProvider);
  ref.invalidate(transactionsProvider);
}
