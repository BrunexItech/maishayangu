import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqlite3/open.dart';

part 'app_database.g.dart';

/// Local cache of a user's own finance transactions (§14.1: offline-first;
/// §1 principle 7 "logging and viewing work without data"). Only the one
/// field set the app actually renders is kept — this mirrors the server
/// row, it is not the system of record (Postgres is).
class LocalTransactions extends Table {
  TextColumn get id => text()(); // server UUID once synced, or a local temp id before that
  TextColumn get direction => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get counterparty => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  BoolColumn get pendingSync => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Writes made while offline (or that simply haven't been confirmed by the
/// server yet). Flushed by core/sync/sync_service.dart as soon as the app is
/// back online — §1 principle 7 "sync is safe when back online": each
/// outbox row carries everything needed to retry the exact same POST,
/// idempotently, without double-submitting.
class OutboxTransactions extends Table {
  TextColumn get localId => text()(); // matches a LocalTransactions.id with pendingSync = true
  TextColumn get accountId => text()();
  TextColumn get direction => text()();
  IntColumn get amountMinor => integer()();
  TextColumn get counterparty => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {localId};
}

/// §8 / §16.3 #3: cycle data is local-only by default — there is no
/// server-side table or API route for it at all (unlike LocalTransactions,
/// which mirrors a server row). Encrypted by the same SQLCipher database as
/// everything else in this file; an opt-in encrypted backup is a Phase 2+
/// follow-up, not built yet, so today "local-only" is simply the only
/// place this data exists.
class CycleLogs extends Table {
  TextColumn get id => text()();
  DateTimeColumn get periodStart => dateTime()();
  DateTimeColumn get periodEnd => dateTime().nullable()();
  // {"2026-03-01": "medium", "2026-03-02": "heavy", ...} — day -> flow level.
  TextColumn get flowByDayJson => text().withDefault(const Constant('{}'))();

  @override
  Set<Column> get primaryKey => {id};
}

class CycleSymptoms extends Table {
  TextColumn get id => text()();
  TextColumn get cycleLogId => text().references(CycleLogs, #id)();
  TextColumn get symptom => text()();
  TextColumn get severity => text().nullable()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [LocalTransactions, OutboxTransactions, CycleLogs, CycleSymptoms])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// For tests only — an unencrypted in-memory database, so test code never
  /// touches platform secure storage or a real file.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(cycleLogs);
            await m.createTable(cycleSymptoms);
          }
        },
      );
}

/// §13.2/§14.1: the local store is encrypted with SQLCipher, keyed by a
/// passphrase held in platform secure storage (Keystore/Keychain) — never in
/// app code or a plain preferences file. A fresh random passphrase is
/// generated once per install and never leaves the device.
LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final dbFile = File(p.join(directory.path, 'maisha_yangu.sqlite'));

    const storage = FlutterSecureStorage();
    const passphraseKey = 'sqlcipher_passphrase';
    var passphrase = await storage.read(key: passphraseKey);
    if (passphrase == null) {
      // Cryptographically secure, not a timestamp/hash-based guessable value
      // — SQLCipher's protection is only as good as this passphrase.
      final randomBytes = List<int>.generate(32, (_) => Random.secure().nextInt(256));
      passphrase = base64Url.encode(randomBytes);
      await storage.write(key: passphraseKey, value: passphrase);
    }

    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
    return NativeDatabase.createInBackground(
      dbFile,
      setup: (database) {
        database.execute("PRAGMA key = '$passphrase';");
      },
    );
  });
}
