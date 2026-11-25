import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_providers.dart';
import 'finance_repository.dart';

final financeRepositoryProvider = Provider<FinanceRepository>(
  (ref) => FinanceRepository(ref.watch(apiClientProvider)),
);

final accountsProvider = FutureProvider.autoDispose<List<FinanceAccount>>(
  (ref) => ref.watch(financeRepositoryProvider).listAccounts(),
);

final transactionsProvider = FutureProvider.autoDispose<List<FinanceTransaction>>(
  (ref) => ref.watch(financeRepositoryProvider).listTransactions(),
);

final categoriesProvider = FutureProvider.autoDispose<List<TransactionCategory>>(
  (ref) => ref.watch(financeRepositoryProvider).listCategories(),
);

final budgetsProvider = FutureProvider.autoDispose<List<Budget>>(
  (ref) => ref.watch(financeRepositoryProvider).listBudgets(),
);

final savingsGoalsProvider = FutureProvider.autoDispose<List<SavingsGoal>>(
  (ref) => ref.watch(financeRepositoryProvider).listSavingsGoals(),
);

final debtsProvider = FutureProvider.autoDispose<List<Debt>>(
  (ref) => ref.watch(financeRepositoryProvider).listDebts(),
);

final billsProvider = FutureProvider.autoDispose<List<Bill>>(
  (ref) => ref.watch(financeRepositoryProvider).listBills(),
);
