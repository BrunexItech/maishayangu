import '../../../core/network/api_client.dart';

class FinanceAccount {
  FinanceAccount({required this.id, required this.name, required this.type, required this.currency});

  final String id;
  final String name;
  final String type;
  final String currency;

  factory FinanceAccount.fromJson(Map<String, dynamic> json) => FinanceAccount(
        id: json['id'] as String,
        name: json['name'] as String,
        type: json['type'] as String,
        currency: json['currency'] as String,
      );
}

class SavingsGoal {
  SavingsGoal({required this.id, required this.title, required this.targetMinor, required this.currentMinor});
  final String id;
  final String title;
  final int targetMinor;
  final int currentMinor;

  factory SavingsGoal.fromJson(Map<String, dynamic> json) => SavingsGoal(
        id: json['id'] as String,
        title: json['title'] as String,
        targetMinor: json['target_minor'] as int,
        currentMinor: json['current_minor_cached'] as int,
      );
}

class Debt {
  Debt({required this.id, required this.name, required this.direction, required this.currentBalanceMinor});
  final String id;
  final String name;
  final String direction;
  final int currentBalanceMinor;

  factory Debt.fromJson(Map<String, dynamic> json) => Debt(
        id: json['id'] as String,
        name: json['name'] as String,
        direction: json['direction'] as String,
        currentBalanceMinor: json['current_balance_minor'] as int,
      );
}

class Bill {
  Bill({required this.id, required this.title, this.amountMinor, required this.dueDate, required this.status});
  final String id;
  final String title;
  final int? amountMinor;
  final DateTime dueDate;
  final String status;

  factory Bill.fromJson(Map<String, dynamic> json) => Bill(
        id: json['id'] as String,
        title: json['title'] as String,
        amountMinor: json['amount_minor'] as int?,
        dueDate: DateTime.parse(json['due_date'] as String),
        status: json['status'] as String,
      );
}

class TransactionCategory {
  TransactionCategory({required this.id, required this.name, required this.kind});
  final String id;
  final String name;
  final String kind;

  factory TransactionCategory.fromJson(Map<String, dynamic> json) => TransactionCategory(
        id: json['id'] as String,
        name: json['name'] as String,
        kind: json['kind'] as String,
      );
}

class Budget {
  Budget({required this.id, required this.periodType, required this.amountMinor});
  final String id;
  final String periodType;
  final int amountMinor;

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
        id: json['id'] as String,
        periodType: json['period_type'] as String,
        amountMinor: json['amount_minor'] as int,
      );
}

class FinanceTransaction {
  FinanceTransaction({
    required this.id,
    required this.direction,
    required this.amountMinor,
    required this.occurredAt,
    this.counterparty,
    this.notes,
    this.categoryId,
  });

  final String id;
  final String direction;
  final int amountMinor;
  final DateTime occurredAt;
  final String? counterparty;
  final String? notes;
  final String? categoryId;

  factory FinanceTransaction.fromJson(Map<String, dynamic> json) => FinanceTransaction(
        id: json['id'] as String,
        direction: json['direction'] as String,
        amountMinor: json['amount_minor'] as int,
        occurredAt: DateTime.parse(json['occurred_at'] as String),
        counterparty: json['counterparty'] as String?,
        notes: json['notes'] as String?,
        categoryId: json['category_id'] as String?,
      );
}

/// Talks to backend/src/modules/finance/router.ts. Amounts are always
/// integer minor units end to end (§5 convention) — never a double.
class FinanceRepository {
  FinanceRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<List<FinanceAccount>> listAccounts() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/finance/accounts');
    return response.data!.map((e) => FinanceAccount.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<FinanceAccount> createAccount({required String name, required String type, int openingBalanceMinor = 0}) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/finance/accounts', data: {
      'name': name,
      'type': type,
      'openingBalanceMinor': openingBalanceMinor,
    });
    return FinanceAccount.fromJson(response.data!);
  }

  Future<List<TransactionCategory>> listCategories() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/finance/categories');
    return response.data!.map((e) => TransactionCategory.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Budget>> listBudgets() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/finance/budgets');
    return response.data!.map((e) => Budget.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<SavingsGoal>> listSavingsGoals() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/finance/savings-goals');
    return response.data!.map((e) => SavingsGoal.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<Debt>> listDebts() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/finance/debts');
    return response.data!.map((e) => Debt.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<int> getAccountBalance(String accountId) async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/finance/accounts/$accountId/balance');
    return response.data!['balanceMinor'] as int;
  }

  Future<List<FinanceTransaction>> listTransactions({String? accountId}) async {
    final response = await _apiClient.dio.get<List<dynamic>>(
      '/finance/transactions',
      queryParameters: accountId != null ? {'accountId': accountId} : null,
    );
    return response.data!.map((e) => FinanceTransaction.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// §5.2/§5.3: income/expense only — never a transfer (that's createTransfer).
  Future<FinanceTransaction> createTransaction({
    required String accountId,
    required String direction, // 'income' | 'expense' | 'fee'
    required int amountMinor,
    required DateTime occurredAt,
    String? counterparty,
    String? notes,
    String? mpesaCode,
    String? categoryId,
    String source = 'manual',
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/finance/transactions', data: {
      'accountId': accountId,
      'direction': direction,
      'amountMinor': amountMinor,
      'occurredAt': occurredAt.toIso8601String(),
      if (counterparty != null) 'counterparty': counterparty,
      if (notes != null) 'notes': notes,
      if (mpesaCode != null) 'mpesaCode': mpesaCode,
      if (categoryId != null) 'categoryId': categoryId,
      'source': source,
    });
    return FinanceTransaction.fromJson(response.data!);
  }

  // --- Budgets (§5.5) -------------------------------------------------------

  Future<void> createBudget({required String categoryId, required String periodType, required int amountMinor}) {
    return _apiClient.dio.post<dynamic>('/finance/budgets', data: {
      'categoryId': categoryId,
      'periodType': periodType,
      'amountMinor': amountMinor,
    });
  }

  // --- Savings goals (§5.7) -------------------------------------------------

  Future<SavingsGoal> createSavingsGoal({required String title, required int targetMinor}) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/finance/savings-goals', data: {
      'title': title,
      'targetMinor': targetMinor,
    });
    return SavingsGoal.fromJson(response.data!);
  }

  // --- Debts (§5.8) ----------------------------------------------------------

  Future<Debt> createDebt({
    required String name,
    required String lenderType,
    required String direction,
    required int principalMinor,
    required int currentBalanceMinor,
    int? minimumPaymentMinor,
    double? interestRatePct,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/finance/debts', data: {
      'name': name,
      'lenderType': lenderType,
      'direction': direction,
      'principalMinor': principalMinor,
      'currentBalanceMinor': currentBalanceMinor,
      if (minimumPaymentMinor != null) 'minimumPaymentMinor': minimumPaymentMinor,
      if (interestRatePct != null) 'interestRatePct': interestRatePct,
    });
    return Debt.fromJson(response.data!);
  }

  /// §5.8: explicitly "not financial advice" — the label the server returns
  /// alongside the schedule must always be shown with it, never dropped.
  Future<Map<String, dynamic>> getDebtPayoffPlan({required String method, int extraMonthlyMinor = 0}) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/finance/debts/payoff-plan', data: {
      'method': method,
      'extraMonthlyMinor': extraMonthlyMinor,
    });
    return response.data!;
  }

  /// §5.4: a transfer between the user's own accounts — never counted as
  /// income/expense; always written as both legs together by the server.
  Future<void> createTransfer({
    required String fromAccountId,
    required String toAccountId,
    required int amountMinor,
    required DateTime occurredAt,
  }) {
    return _apiClient.dio.post<dynamic>('/finance/transfers', data: {
      'fromAccountId': fromAccountId,
      'toAccountId': toAccountId,
      'amountMinor': amountMinor,
      'occurredAt': occurredAt.toIso8601String(),
    });
  }

  // --- Bills and reminders (§5.9) -------------------------------------------

  Future<List<Bill>> listBills() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/finance/bills');
    return response.data!.map((e) => Bill.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Bill> createBill({required String title, int? amountMinor, required DateTime dueDate}) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/finance/bills', data: {
      'title': title,
      if (amountMinor != null) 'amountMinor': amountMinor,
      'dueDate': dueDate.toIso8601String(),
    });
    return Bill.fromJson(response.data!);
  }

  Future<void> markBillPaid(String billId) {
    return _apiClient.dio.post<dynamic>('/finance/bills/$billId/mark-paid');
  }

  Future<void> snoozeBill(String billId, DateTime newDueDate) {
    return _apiClient.dio.post<dynamic>('/finance/bills/$billId/snooze', data: {
      'newDueDate': newDueDate.toIso8601String(),
    });
  }

  /// §12.3: called only after the file has actually been written to disk
  /// (see ReportsScreen._export) — never before, and never on its own.
  Future<void> logReportExport({required String reportType, required String format, List<String> dataCategories = const []}) {
    return _apiClient.dio.post<dynamic>('/reports/log-export', data: {
      'reportType': reportType,
      'format': format,
      'dataCategories': dataCategories,
    });
  }
}
