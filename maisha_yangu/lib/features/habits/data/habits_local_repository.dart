import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/app_database.dart';

const _uuid = Uuid();

/// Local-only data for this module: a routine's in-progress/completed
/// execution state (so it survives an app restart — §11 "allow pausing...
/// allow resuming") and reminder preferences for habits/routines (no
/// backend reminders table exists for any module in this app; reminders
/// are always scheduled client-side).
class HabitsLocalRepository {
  HabitsLocalRepository(this._db);
  final AppDatabase _db;

  // --- Routine execution ---

  Future<String> startExecution(String routineId) async {
    final id = _uuid.v4();
    await _db.into(_db.routineExecutions).insert(RoutineExecutionsCompanion.insert(id: id, routineId: routineId));
    return id;
  }

  Future<RoutineExecution?> getActiveExecution(String routineId) {
    return (_db.select(_db.routineExecutions)
          ..where((t) => t.routineId.equals(routineId) & t.status.equals('in_progress'))
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> updateExecutionStep(String executionId, int stepIndex) {
    return (_db.update(_db.routineExecutions)..where((t) => t.id.equals(executionId)))
        .write(RoutineExecutionsCompanion(currentStepIndex: Value(stepIndex)));
  }

  Future<void> finishExecution(String executionId, {required String status}) {
    return (_db.update(_db.routineExecutions)..where((t) => t.id.equals(executionId))).write(
      RoutineExecutionsCompanion(completedAt: Value(DateTime.now()), status: Value(status)),
    );
  }

  Future<List<RoutineExecution>> listCompletedExecutions(String routineId) {
    return (_db.select(_db.routineExecutions)
          ..where((t) => t.routineId.equals(routineId) & t.status.equals('completed'))
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)]))
        .get();
  }

  // --- Reminders (shared by habits and routines) ---

  Future<HabitModuleReminder?> getReminder(String entityType, String entityId) {
    return (_db.select(_db.habitModuleReminders)
          ..where((t) => t.entityType.equals(entityType) & t.entityId.equals(entityId)))
        .getSingleOrNull();
  }

  Future<void> saveReminder(
    String entityType,
    String entityId, {
    required bool enabled,
    required int hour,
    required int minute,
    List<int> repeatDays = const [],
  }) {
    return _db.into(_db.habitModuleReminders).insertOnConflictUpdate(
          HabitModuleRemindersCompanion.insert(
            entityType: entityType,
            entityId: entityId,
            enabled: Value(enabled),
            hour: Value(hour),
            minute: Value(minute),
            repeatDaysJson: Value(jsonEncode(repeatDays)),
          ),
        );
  }

  Future<List<HabitModuleReminder>> listReminders(String entityType) {
    return (_db.select(_db.habitModuleReminders)..where((t) => t.entityType.equals(entityType) & t.enabled.equals(true))).get();
  }
}
