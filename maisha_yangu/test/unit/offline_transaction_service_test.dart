import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/core/database/app_database.dart';
import 'package:maisha_yangu/core/sync/sync_service.dart';
import 'package:maisha_yangu/features/finance/data/offline_transaction_service.dart';

/// Exercises the offline-first write path itself (§1 principle 7, §14.2) —
/// not just that it compiles. The real SyncService isn't exercised here
/// since it needs a real network dependency; its push/pull logic is covered
/// by reading the code and backend/src/modules/finance tests on the server
/// side of the same contract.

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('logging a transaction writes both a local cache row and an outbox row', () async {
    final service = OfflineTransactionService(db, _FakeSyncService());

    await service.logTransactionOfflineFirst(
      accountId: 'acc-1',
      direction: 'expense',
      amountMinor: 50000,
      occurredAt: DateTime(2026, 11, 24, 10, 0),
      counterparty: 'Naivas',
    );

    final cached = await db.select(db.localTransactions).get();
    final outbox = await db.select(db.outboxTransactions).get();

    expect(cached, hasLength(1));
    expect(cached.single.amountMinor, 50000);
    expect(cached.single.pendingSync, isTrue);
    expect(cached.single.counterparty, 'Naivas');

    expect(outbox, hasLength(1));
    expect(outbox.single.accountId, 'acc-1');
    expect(outbox.single.direction, 'expense');
  });

  test('watchCachedTransactions emits the newly logged transaction, newest first', () async {
    final service = OfflineTransactionService(db, _FakeSyncService());

    await service.logTransactionOfflineFirst(
      accountId: 'acc-1',
      direction: 'expense',
      amountMinor: 10000,
      occurredAt: DateTime(2026, 11, 20),
    );
    await service.logTransactionOfflineFirst(
      accountId: 'acc-1',
      direction: 'income',
      amountMinor: 20000,
      occurredAt: DateTime(2026, 11, 24),
    );

    final snapshot = await service.watchCachedTransactions().first;
    expect(snapshot, hasLength(2));
    expect(snapshot.first.amountMinor, 20000); // most recent occurredAt first
  });

  test('two offline entries both survive even with no connectivity (outbox accumulates)', () async {
    final service = OfflineTransactionService(db, _FakeSyncService());

    await service.logTransactionOfflineFirst(
      accountId: 'acc-1',
      direction: 'expense',
      amountMinor: 1000,
      occurredAt: DateTime(2026, 11, 1),
    );
    await service.logTransactionOfflineFirst(
      accountId: 'acc-1',
      direction: 'expense',
      amountMinor: 2000,
      occurredAt: DateTime(2026, 11, 2),
    );

    final outbox = await db.select(db.outboxTransactions).get();
    expect(outbox, hasLength(2));
  });
}

class _FakeSyncService implements SyncServiceLike {
  @override
  Future<void> flushOutbox() async {
    // Simulates "still offline" — the real SyncService would attempt a
    // network call here; tests never touch the network.
  }
}

