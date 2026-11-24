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

class FinanceTransaction {
  FinanceTransaction({
    required this.id,
    required this.direction,
    required this.amountMinor,
    required this.occurredAt,
    this.counterparty,
    this.notes,
  });

  final String id;
  final String direction;
  final int amountMinor;
  final DateTime occurredAt;
  final String? counterparty;
  final String? notes;

  factory FinanceTransaction.fromJson(Map<String, dynamic> json) => FinanceTransaction(
        id: json['id'] as String,
        direction: json['direction'] as String,
        amountMinor: json['amount_minor'] as int,
        occurredAt: DateTime.parse(json['occurred_at'] as String),
        counterparty: json['counterparty'] as String?,
        notes: json['notes'] as String?,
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
      'source': source,
    });
    return FinanceTransaction.fromJson(response.data!);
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
}
