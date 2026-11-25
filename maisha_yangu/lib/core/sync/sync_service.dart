import 'package:drift/drift.dart';
import '../database/app_database.dart';
import '../network/api_client.dart';

/// §1 principle 7 ("offline-tolerant... sync is safe when back online") and
/// §14.2 (client-generated id, push queued changes, then pull). This is the
/// pattern applied so far to one module (finance transactions) as the
/// concrete proof of the architecture — extending it to other modules is
/// the same shape, tracked as incremental follow-up in
/// docs/architecture/roadmap.md rather than half-built everywhere at once.
/// Minimal interface so OfflineTransactionService can be tested with a fake
/// that never touches the network, instead of depending on the concrete
/// SyncService (which needs a real ApiClient).
abstract class SyncServiceLike {
  Future<void> flushOutbox();
}

class SyncService implements SyncServiceLike {
  SyncService(this._db, this._apiClient);

  final AppDatabase _db;
  final ApiClient _apiClient;

  /// Pushes every outbox row to the server, oldest first. Each row is only
  /// removed from the outbox after the server confirms it — if the app is
  /// killed mid-sync, the next flush just retries the same rows, and the
  /// server's own M-Pesa-code de-duplication (§6.2) or idempotent
  /// insert makes a retried push safe rather than a duplicate.
  @override
  Future<void> flushOutbox() async {
    final pending = await _db.select(_db.outboxTransactions).get();

    for (final item in pending) {
      try {
        final response = await _apiClient.dio.post<Map<String, dynamic>>('/finance/transactions', data: {
          'accountId': item.accountId,
          'direction': item.direction,
          'amountMinor': item.amountMinor,
          'occurredAt': item.occurredAt.toIso8601String(),
          if (item.counterparty != null) 'counterparty': item.counterparty,
          'source': 'manual',
        });
        final serverId = response.data!['id'] as String;

        await _db.transaction(() async {
          // Replace the temporary local row with the server-confirmed one —
          // same local slot, now carrying the real id and pendingSync=false.
          await (_db.delete(_db.localTransactions)..where((t) => t.id.equals(item.localId))).go();
          await _db.into(_db.localTransactions).insertOnConflictUpdate(LocalTransactionsCompanion.insert(
                id: serverId,
                direction: item.direction,
                amountMinor: item.amountMinor,
                counterparty: Value(item.counterparty),
                occurredAt: item.occurredAt,
                pendingSync: const Value(false),
              ));
          await (_db.delete(_db.outboxTransactions)..where((t) => t.localId.equals(item.localId))).go();
        });
      } catch (_) {
        // Still offline, or the server rejected it — leave it queued and
        // try the rest; never let one failure block the whole flush.
        continue;
      }
    }
  }

  /// Pulls the server's current transaction list and replaces the local
  /// cache's synced rows (anything still pendingSync is left alone — it
  /// hasn't reached the server yet, so the server's list can't include it).
  Future<void> refreshFromServer() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/finance/transactions');
    final serverRows = response.data!.cast<Map<String, dynamic>>();

    await _db.transaction(() async {
      await (_db.delete(_db.localTransactions)..where((t) => t.pendingSync.equals(false))).go();
      for (final row in serverRows) {
        await _db.into(_db.localTransactions).insertOnConflictUpdate(LocalTransactionsCompanion.insert(
              id: row['id'] as String,
              direction: row['direction'] as String,
              amountMinor: row['amount_minor'] as int,
              counterparty: Value(row['counterparty'] as String?),
              occurredAt: DateTime.parse(row['occurred_at'] as String),
              pendingSync: const Value(false),
            ));
      }
    });
  }
}
