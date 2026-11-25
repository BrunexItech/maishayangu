import 'dart:async';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/app_database.dart';
import '../../../core/sync/sync_service.dart';

const _uuid = Uuid();

/// §1 principle 7 / §14.2: the offline-first write path for expense/income
/// entry — the one §3 calls out explicitly ("quick log... saved locally in
/// under 300ms; works offline"). Writing to Postgres over the network is
/// not on this path at all; it happens later, via [SyncService.flushOutbox].
///
/// This is deliberately scoped to one flow (manual income/expense entry) as
/// the concrete, working proof of the offline architecture, rather than a
/// half-wired version of it across every module at once — the finance
/// screens that call FinanceRepository directly still require a network
/// round trip today, and migrating them onto this pattern is the natural
/// next increment (docs/architecture/roadmap.md), not a redesign.
class OfflineTransactionService {
  OfflineTransactionService(this._db, this._syncService);

  final AppDatabase _db;
  final SyncServiceLike _syncService;

  Future<void> logTransactionOfflineFirst({
    required String accountId,
    required String direction,
    required int amountMinor,
    required DateTime occurredAt,
    String? counterparty,
  }) async {
    final localId = _uuid.v4();

    // Both inserts happen in one local transaction — the cache row the UI
    // reads and the outbox row the sync service later pushes are never out
    // of step with each other, even if the app is killed right after this.
    await _db.transaction(() async {
      await _db.into(_db.localTransactions).insert(LocalTransactionsCompanion.insert(
            id: localId,
            direction: direction,
            amountMinor: amountMinor,
            counterparty: Value(counterparty),
            occurredAt: occurredAt,
            pendingSync: const Value(true),
          ));
      await _db.into(_db.outboxTransactions).insert(OutboxTransactionsCompanion.insert(
            localId: localId,
            accountId: accountId,
            direction: direction,
            amountMinor: amountMinor,
            counterparty: Value(counterparty),
            occurredAt: occurredAt,
          ));
    });

    // Best-effort immediate push — if there's no connectivity this just
    // fails silently and the row stays queued; nothing the caller needs to
    // wait on, since the local write above already made this durable.
    unawaited(_syncService.flushOutbox());
  }

  Stream<List<LocalTransaction>> watchCachedTransactions() {
    return (_db.select(_db.localTransactions)..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])).watch();
  }
}
