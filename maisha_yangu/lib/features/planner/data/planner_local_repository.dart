import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';

/// Local-only one-off reminder preferences for Planner items (tasks, events,
/// time blocks, daily planning, weekly review) — same "never claim a
/// reminder is active unless actually scheduled" discipline as every other
/// module's reminders.
class PlannerLocalRepository {
  PlannerLocalRepository(this._db);
  final AppDatabase _db;

  Future<PlannerReminder?> getReminder(String entityType, String entityId) {
    return (_db.select(_db.plannerReminders)..where((t) => t.entityType.equals(entityType) & t.entityId.equals(entityId))).getSingleOrNull();
  }

  Future<void> saveReminder(String entityType, String entityId, {required bool enabled, required DateTime remindAt}) {
    return _db.into(_db.plannerReminders).insertOnConflictUpdate(
          PlannerRemindersCompanion.insert(entityType: entityType, entityId: entityId, enabled: Value(enabled), remindAt: remindAt),
        );
  }

  Future<void> deleteReminder(String entityType, String entityId) {
    return (_db.delete(_db.plannerReminders)..where((t) => t.entityType.equals(entityType) & t.entityId.equals(entityId))).go();
  }
}
