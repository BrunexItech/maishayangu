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
