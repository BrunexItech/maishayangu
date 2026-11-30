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
/// Maps to the menstrual-cycle spec's "CycleRecord" (§16.1). `status` is
/// derived from `periodEnd` being null rather than stored twice — there is
/// no way for the two to disagree.
class CycleLogs extends Table {
  TextColumn get id => text()();
  DateTimeColumn get periodStart => dateTime()();
  DateTimeColumn get periodEnd => dateTime().nullable()();
  // {"2026-03-01": "medium", "2026-03-02": "heavy", ...} — day -> flow level.
  // Legacy single-call flow setter (cycle_repository.setFlowForDay); the
  // structured per-day CycleDailyFlows table below is the one new screens
  // write to, but this stays so existing data and tests keep working.
  TextColumn get flowByDayJson => text().withDefault(const Constant('{}'))();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Spec §16.2 "DailyFlowRecord" — one row per logged day, independent of the
/// legacy [CycleLogs.flowByDayJson] blob, so a day's flow can carry its own
/// note and be queried/edited on its own.
class CycleDailyFlows extends Table {
  TextColumn get id => text()();
  TextColumn get cycleLogId => text().references(CycleLogs, #id)();
  DateTimeColumn get date => dateTime()();
  TextColumn get flowIntensity => text()(); // light | medium | heavy | very_heavy
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Spec §16.3 "SymptomRecord". Tied to a calendar [date] first and foremost
/// (symptoms can be logged on a day with no open period); [cycleLogId] is
/// kept only as an optional convenience link to the period that was open on
/// that date, never required.
class CycleSymptoms extends Table {
  TextColumn get id => text()();
  TextColumn get cycleLogId => text().nullable().references(CycleLogs, #id)();
  DateTimeColumn get date => dateTime().withDefault(currentDateAndTime)();
  TextColumn get symptom => text()();
  TextColumn get category => text().withDefault(const Constant('physical'))(); // physical | emotional | other
  TextColumn get severity => text().nullable()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Spec §16.4 "DailyCycleCheckIn" — one row per day a mood/note check-in was
/// recorded, replacing the earlier `mood_<key>` tag piggybacked onto
/// [CycleSymptoms].
class CycleCheckIns extends Table {
  TextColumn get id => text()();
  DateTimeColumn get date => dateTime()();
  TextColumn get mood => text().nullable()();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Spec §16.5 "CyclePreferences" — a single local row (this app has one
/// local user per device already; there is no multi-profile concept to key
/// this by), holding optional typical-length overrides and reminder/
/// prediction preferences as JSON blobs rather than one column per toggle,
/// so adding a new reminder type later doesn't need another migration.
class CyclePreferencesTable extends Table {
  TextColumn get id => text()();
  IntColumn get typicalCycleLengthDays => integer().nullable()();
  IntColumn get typicalPeriodDurationDays => integer().nullable()();
  TextColumn get reminderPreferencesJson => text().withDefault(const Constant('{}'))();
  TextColumn get predictionPreferencesJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Preventive Health & Hypertension module (local-only, same rationale as
/// the cycle tables above): a local pulse-rate cache keyed by the BP
/// measurement's server id. The live backend's `health_measurements` BP
/// schema (backend/src/modules/health/schemas.ts) has no pulse column and
/// this build does not redeploy the backend, so pulse is recorded and
/// shown locally rather than silently dropped by the server or faked as
/// "saved" when it isn't.
class HealthPulseCache extends Table {
  TextColumn get measurementId => text()(); // server-assigned health_measurements.id
  IntColumn get pulseBpm => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {measurementId};
}

/// §10 HealthRiskAssessment — every assessment is kept forever once
/// created (never edited in place) so "do not silently alter historical
/// assessments when the assessment logic changes" holds by construction;
/// a re-assessment is always a new row with its own [assessmentVersion].
class HealthRiskAssessments extends Table {
  TextColumn get id => text()();
  TextColumn get assessmentType => text().withDefault(const Constant('hypertension'))();
  IntColumn get assessmentVersion => integer()();
  DateTimeColumn get assessmentDate => dateTime().withDefault(currentDateAndTime)();
  TextColumn get inputsJson => text()();
  TextColumn get resultJson => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// §7/§10 HealthAction — one row per Prevention Plan action. Progress is
/// derived from [HealthActionCompletions] rows, never stored as a mutable
/// counter, so the completion history itself stays the source of truth.
class HealthActions extends Table {
  TextColumn get id => text()();
  TextColumn get actionType => text()(); // activity | diet | sodium | sleep | stress | monitoring | screening | consult
  TextColumn get title => text()();
  TextColumn get description => text().nullable()();
  TextColumn get frequency => text()(); // daily | weekly | monthly | once
  TextColumn get target => text().nullable()();
  DateTimeColumn get startDate => dateTime().withDefault(currentDateAndTime)();
  TextColumn get status => text().withDefault(const Constant('active'))(); // active | paused | completed
  TextColumn get linkedGoalId => text().nullable()(); // optional link into the existing Goals feature (server-side id)
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class HealthActionCompletions extends Table {
  TextColumn get id => text()();
  TextColumn get actionId => text().references(HealthActions, #id)();
  DateTimeColumn get completedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Single local row (same pattern as [CyclePreferencesTable]) holding the
/// handful of inputs the risk assessment and BMI calculation need but that
/// have nowhere else to live yet (no profile/height field exists elsewhere
/// in the app), plus this module's reminder toggles.
class HealthPreferencesTable extends Table {
  TextColumn get id => text()();
  RealColumn get heightCm => real().nullable()();
  TextColumn get reminderPreferencesJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Fitness Assessment (§5) answers — a single local row, same pattern as
/// [HealthPreferencesTable]. Entirely optional/skippable, so every field is
/// nullable; recommendations fall back to goal-agnostic defaults when empty.
class FitnessProfileTable extends Table {
  TextColumn get id => text()();
  TextColumn get goal => text().nullable()(); // general_fitness|weight_management|strength|cardio|flexibility|mobility|endurance|daily_activity|beginner
  TextColumn get activityLevel => text().nullable()(); // sedentary|light|moderate|active
  TextColumn get experience => text().nullable()(); // beginner|intermediate|advanced
  IntColumn get availableMinutesPerSession => integer().nullable()();
  TextColumn get equipmentJson => text().withDefault(const Constant('[]'))();
  TextColumn get location => text().nullable()(); // home|gym|outdoor
  TextColumn get preferredDaysJson => text().withDefault(const Constant('[]'))();
  TextColumn get mobilityLimitationsJson => text().withDefault(const Constant('[]'))();
  TextColumn get healthLimitationsJson => text().withDefault(const Constant('[]'))();
  TextColumn get reminderPreferencesJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// A user-built weekly workout plan (§9 Workout Plan Builder). Exercises
/// referenced by [WorkoutPlanExercises.exerciseId] come from the static,
/// bundled exercise catalog (domain/exercise_catalog.dart), not a DB table —
/// there is no backend exercise-content service, so the catalog ships with
/// the app, same as Cycle's education content.
class WorkoutPlans extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get goal => text().nullable()();
  TextColumn get scheduleDaysJson => text().withDefault(const Constant('[]'))(); // e.g. ["mon","wed","fri"]
  TextColumn get status => text().withDefault(const Constant('active'))(); // active|archived
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class WorkoutPlanExercises extends Table {
  TextColumn get id => text()();
  TextColumn get planId => text().references(WorkoutPlans, #id)();
  TextColumn get exerciseId => text()();
  IntColumn get orderIndex => integer().withDefault(const Constant(0))();
  IntColumn get sets => integer().nullable()();
  IntColumn get reps => integer().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
  IntColumn get restSeconds => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// One Active Workout session (§10/§11). [durationSeconds] and
/// [completedAt] are only set once the user finishes or explicitly ends it
/// — an abandoned session is never silently counted as completed (§11).
class WorkoutSessions extends Table {
  TextColumn get id => text()();
  TextColumn get planId => text().nullable().references(WorkoutPlans, #id)();
  DateTimeColumn get startedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get completedAt => dateTime().nullable()();
  IntColumn get durationSeconds => integer().nullable()();
  TextColumn get status => text().withDefault(const Constant('in_progress'))(); // in_progress|completed|abandoned
  TextColumn get notes => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class WorkoutSessionExercises extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(WorkoutSessions, #id)();
  TextColumn get exerciseId => text()();
  IntColumn get setsCompleted => integer().nullable()();
  IntColumn get repsCompleted => integer().nullable()();
  IntColumn get durationSecondsCompleted => integer().nullable()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Shopping (§17-§31). Entirely local — there is no backend shopping
/// module; Finance integration (§30) happens by calling the existing
/// `/finance/transactions` endpoint and recording the resulting server-side
/// transaction id in [ShoppingPurchaseLinks], never by duplicating Finance's
/// own tables.
class ShoppingLists extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get category => text().nullable()();
  IntColumn get budgetMinor => integer().nullable()();
  DateTimeColumn get shoppingDate => dateTime().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('active'))(); // active|completed|archived
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class ShoppingItems extends Table {
  TextColumn get id => text()();
  TextColumn get listId => text().references(ShoppingLists, #id)();
  TextColumn get productId => text().nullable()(); // barcode, if scanned/looked up
  TextColumn get name => text()();
  RealColumn get quantity => real().withDefault(const Constant(1))();
  TextColumn get unit => text().nullable()();
  IntColumn get expectedPriceMinor => integer().nullable()();
  IntColumn get actualPriceMinor => integer().nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get priority => text().withDefault(const Constant('important'))(); // essential|important|optional
  BoolColumn get purchased => boolean().withDefault(const Constant(false))();
  TextColumn get notes => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Cached product lookups (§24/§29), keyed by barcode. [source]/
/// [verificationStatus] keep sourced-vs-user-entered information
/// distinguishable in the UI, per §24's "clearly distinguish verified,
/// sourced and user-entered information."
class ProductCache extends Table {
  TextColumn get barcode => text()();
  TextColumn get name => text().nullable()();
  TextColumn get brand => text().nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get imageUrl => text().nullable()();
  TextColumn get ingredientsText => text().nullable()();
  TextColumn get nutritionJson => text().nullable()(); // per-serving/per-100g facts, as returned by the provider
  TextColumn get servingSize => text().nullable()();
  TextColumn get allergensJson => text().withDefault(const Constant('[]'))();
  TextColumn get source => text().withDefault(const Constant('off'))(); // off|user
  TextColumn get verificationStatus => text().withDefault(const Constant('unverified'))(); // verified|unverified|user_entered
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {barcode};
}

/// §22 "the user should not have to record the same expense twice" — one
/// row per shopping list that has had its spend recorded into Pesa Yangu,
/// holding the server-side transaction id so re-tapping "record spending"
/// updates understanding of state rather than creating a duplicate.
class ShoppingPurchaseLinks extends Table {
  TextColumn get id => text()();
  TextColumn get listId => text().references(ShoppingLists, #id)();
  TextColumn get financeTransactionId => text()();
  IntColumn get amountMinor => integer()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// Habits & Lifestyle module. Habit/Routine *definitions* and completion
/// logs live server-side (reused as-is: backend/src/modules/productivity).
/// What's local-only, same precedent as Fitness's WorkoutSessions: a
/// routine's in-progress/completed execution state (so it survives an app
/// restart without needing a new backend table) and reminder preferences
/// (no backend reminders table exists for any module — reminders are
/// always scheduled client-side via NotificationScheduler).
class RoutineExecutions extends Table {
  TextColumn get id => text()();
  TextColumn get routineId => text()(); // server-side routine id
  DateTimeColumn get startedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get completedAt => dateTime().nullable()();
  IntColumn get currentStepIndex => integer().withDefault(const Constant(0))();
  TextColumn get status => text().withDefault(const Constant('in_progress'))(); // in_progress|completed|abandoned

  @override
  Set<Column> get primaryKey => {id};
}

/// One row per habit or routine that has a reminder configured. [entityType]
/// is 'habit' | 'routine'; [entityId] is that entity's server-side id.
class HabitModuleReminders extends Table {
  TextColumn get entityType => text()();
  TextColumn get entityId => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(false))();
  IntColumn get hour => integer().withDefault(const Constant(8))();
  IntColumn get minute => integer().withDefault(const Constant(0))();
  TextColumn get repeatDaysJson => text().withDefault(const Constant('[]'))(); // [] = every day

  @override
  Set<Column> get primaryKey => {entityType, entityId};
}

/// §16 Personal Vision Board — kept local-only (images are local device
/// files; there is no object storage configured for this app to sync them
/// through), unlike the rest of Goals data which is backend-authoritative.
class VisionBoards extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class VisionBoardElements extends Table {
  TextColumn get id => text()();
  TextColumn get boardId => text()();
  TextColumn get type => text()(); // image|goal|text
  TextColumn get contentJson => text().withDefault(const Constant('{}'))();
  IntColumn get position => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

/// §15 Planner reminders — one-off, tied to a specific date/time (a task's
/// due date, an event's start, a daily-planning nudge), unlike the
/// daily-repeat shape [HabitModuleReminders] uses for habits/goals.
class PlannerReminders extends Table {
  TextColumn get entityType => text()(); // task|event|time_block|daily_plan|weekly_review
  TextColumn get entityId => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(false))();
  DateTimeColumn get remindAt => dateTime()();

  @override
  Set<Column> get primaryKey => {entityType, entityId};
}

@DriftDatabase(tables: [
  LocalTransactions,
  OutboxTransactions,
  CycleLogs,
  CycleSymptoms,
  CycleDailyFlows,
  CycleCheckIns,
  CyclePreferencesTable,
  HealthPulseCache,
  HealthRiskAssessments,
  HealthActions,
  HealthActionCompletions,
  HealthPreferencesTable,
  FitnessProfileTable,
  WorkoutPlans,
  WorkoutPlanExercises,
  WorkoutSessions,
  WorkoutSessionExercises,
  ShoppingLists,
  ShoppingItems,
  ProductCache,
  ShoppingPurchaseLinks,
  RoutineExecutions,
  HabitModuleReminders,
  VisionBoards,
  VisionBoardElements,
  PlannerReminders,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// For tests only — an unencrypted in-memory database, so test code never
  /// touches platform secure storage or a real file.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(cycleLogs);
            await m.createTable(cycleSymptoms);
          }
          if (from < 3) {
            await m.addColumn(cycleLogs, cycleLogs.notes);
            await m.addColumn(cycleSymptoms, cycleSymptoms.date);
            await m.addColumn(cycleSymptoms, cycleSymptoms.category);
            // This is Drift's documented way to apply a column default to existing
            // rows after adding a non-nullable column; no stable alternative exists yet.
            // ignore: experimental_member_use
            await m.alterTable(TableMigration(cycleSymptoms));
            await m.createTable(cycleDailyFlows);
            await m.createTable(cycleCheckIns);
            await m.createTable(cyclePreferencesTable);
          }
          if (from < 4) {
            await m.createTable(healthPulseCache);
            await m.createTable(healthRiskAssessments);
            await m.createTable(healthActions);
            await m.createTable(healthActionCompletions);
            await m.createTable(healthPreferencesTable);
          }
          if (from < 5) {
            await m.createTable(fitnessProfileTable);
            await m.createTable(workoutPlans);
            await m.createTable(workoutPlanExercises);
            await m.createTable(workoutSessions);
            await m.createTable(workoutSessionExercises);
            await m.createTable(shoppingLists);
            await m.createTable(shoppingItems);
            await m.createTable(productCache);
            await m.createTable(shoppingPurchaseLinks);
          }
          if (from < 6) {
            await m.createTable(routineExecutions);
            await m.createTable(habitModuleReminders);
          }
          if (from < 7) {
            await m.createTable(visionBoards);
            await m.createTable(visionBoardElements);
          }
          if (from < 8) {
            await m.createTable(plannerReminders);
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

    // `createInBackground` opens the database in a separate isolate, which
    // does not inherit this isolate's `open.overrideFor` — without also
    // setting it in `isolateSetup`, that background isolate falls back to
    // loading plain `libsqlite3.so` (not bundled; only the cipher library
    // is), and every query fails with "library ... not found" at runtime,
    // silently, since nothing here was exercised by unit tests (those use
    // `AppDatabase.forTesting` with an in-memory, non-isolate connection).
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
    return NativeDatabase.createInBackground(
      dbFile,
      isolateSetup: () async {
        open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
      },
      setup: (database) {
        database.execute("PRAGMA key = '$passphrase';");
      },
    );
  });
}
