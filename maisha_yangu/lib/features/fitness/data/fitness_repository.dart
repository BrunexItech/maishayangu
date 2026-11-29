import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/app_database.dart';
import '../../wellness/data/wellness_repository.dart';

const _uuid = Uuid();

/// Entirely local data for Fitness (profile, plans, sessions) — same
/// single-row-preferences and never-mutate-history idioms as Cycle/Health.
/// Workout completion also calls [WellnessRepository.addActivity] so a
/// finished session shows up in the existing activity log the Health
/// Overview and Wellness screens already read, rather than a second,
/// disconnected activity record (§3 "integrate with Health... where
/// appropriate").
class FitnessRepository {
  FitnessRepository(this._db, this._wellnessRepository);
  final AppDatabase _db;
  final WellnessRepository _wellnessRepository;

  // --- Fitness profile (assessment) ---

  static const _profileRowId = 'local';

  Future<FitnessProfileTableData> getProfile() async {
    final existing = await (_db.select(_db.fitnessProfileTable)..where((t) => t.id.equals(_profileRowId))).getSingleOrNull();
    if (existing != null) return existing;
    return FitnessProfileTableData(
      id: _profileRowId,
      goal: null,
      activityLevel: null,
      experience: null,
      availableMinutesPerSession: null,
      equipmentJson: '[]',
      location: null,
      preferredDaysJson: '[]',
      mobilityLimitationsJson: '[]',
      healthLimitationsJson: '[]',
      reminderPreferencesJson: '{}',
      updatedAt: DateTime.now(),
    );
  }

  Future<void> saveProfile({
    String? goal,
    String? activityLevel,
    String? experience,
    int? availableMinutesPerSession,
    List<String>? equipment,
    String? location,
    List<String>? preferredDays,
    List<String>? mobilityLimitations,
    List<String>? healthLimitations,
    String? reminderPreferencesJson,
  }) async {
    final existing = await getProfile();
    await _db.into(_db.fitnessProfileTable).insertOnConflictUpdate(
          FitnessProfileTableCompanion(
            id: const Value(_profileRowId),
            goal: Value(goal ?? existing.goal),
            activityLevel: Value(activityLevel ?? existing.activityLevel),
            experience: Value(experience ?? existing.experience),
            availableMinutesPerSession: Value(availableMinutesPerSession ?? existing.availableMinutesPerSession),
            equipmentJson: Value(equipment != null ? jsonEncode(equipment) : existing.equipmentJson),
            location: Value(location ?? existing.location),
            preferredDaysJson: Value(preferredDays != null ? jsonEncode(preferredDays) : existing.preferredDaysJson),
            mobilityLimitationsJson: Value(mobilityLimitations != null ? jsonEncode(mobilityLimitations) : existing.mobilityLimitationsJson),
            healthLimitationsJson: Value(healthLimitations != null ? jsonEncode(healthLimitations) : existing.healthLimitationsJson),
            reminderPreferencesJson: Value(reminderPreferencesJson ?? existing.reminderPreferencesJson),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  List<String> decodeList(String json) => (jsonDecode(json) as List<dynamic>).cast<String>();

  // --- Workout plans ---

  Future<String> createPlan({required String name, String? goal, List<String> scheduleDays = const []}) async {
    final id = _uuid.v4();
    await _db.into(_db.workoutPlans).insert(
          WorkoutPlansCompanion.insert(id: id, name: name, goal: Value(goal), scheduleDaysJson: Value(jsonEncode(scheduleDays))),
        );
    return id;
  }

  Future<void> updatePlan(String id, {String? name, List<String>? scheduleDays}) {
    return (_db.update(_db.workoutPlans)..where((t) => t.id.equals(id))).write(
      WorkoutPlansCompanion(
        name: name != null ? Value(name) : const Value.absent(),
        scheduleDaysJson: scheduleDays != null ? Value(jsonEncode(scheduleDays)) : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<String> duplicatePlan(String id) async {
    final plan = await (_db.select(_db.workoutPlans)..where((t) => t.id.equals(id))).getSingle();
    final newId = await createPlan(name: '${plan.name} (copy)', goal: plan.goal, scheduleDays: decodeList(plan.scheduleDaysJson));
    final exercises = await listPlanExercises(id);
    for (final ex in exercises) {
      await addExerciseToPlan(newId, exerciseId: ex.exerciseId, sets: ex.sets, reps: ex.reps, durationSeconds: ex.durationSeconds, restSeconds: ex.restSeconds);
    }
    return newId;
  }

  Future<void> deletePlan(String id) async {
    await (_db.delete(_db.workoutPlanExercises)..where((t) => t.planId.equals(id))).go();
    await (_db.delete(_db.workoutPlans)..where((t) => t.id.equals(id))).go();
  }

  Future<WorkoutPlan> getPlan(String id) {
    return (_db.select(_db.workoutPlans)..where((t) => t.id.equals(id))).getSingle();
  }

  Future<List<WorkoutPlan>> listPlans() {
    return (_db.select(_db.workoutPlans)
          ..where((t) => t.status.equals('active'))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]))
        .get();
  }

  Future<String> addExerciseToPlan(
    String planId, {
    required String exerciseId,
    int? sets,
    int? reps,
    int? durationSeconds,
    int? restSeconds,
    int orderIndex = 0,
  }) async {
    final id = _uuid.v4();
    await _db.into(_db.workoutPlanExercises).insert(
          WorkoutPlanExercisesCompanion.insert(
            id: id,
            planId: planId,
            exerciseId: exerciseId,
            orderIndex: Value(orderIndex),
            sets: Value(sets),
            reps: Value(reps),
            durationSeconds: Value(durationSeconds),
            restSeconds: Value(restSeconds),
          ),
        );
    return id;
  }

  Future<void> removePlanExercise(String id) {
    return (_db.delete(_db.workoutPlanExercises)..where((t) => t.id.equals(id))).go();
  }

  Future<List<WorkoutPlanExercise>> listPlanExercises(String planId) {
    return (_db.select(_db.workoutPlanExercises)
          ..where((t) => t.planId.equals(planId))
          ..orderBy([(t) => OrderingTerm.asc(t.orderIndex)]))
        .get();
  }

  // --- Workout sessions (Active Workout / Completion / History) ---

  Future<WorkoutSession> getSession(String id) {
    return (_db.select(_db.workoutSessions)..where((t) => t.id.equals(id))).getSingle();
  }

  Future<String> startSession({String? planId}) async {
    final id = _uuid.v4();
    await _db.into(_db.workoutSessions).insert(WorkoutSessionsCompanion.insert(id: id, planId: Value(planId)));
    return id;
  }

  Future<void> recordExerciseCompletion(
    String sessionId, {
    required String exerciseId,
    int? setsCompleted,
    int? repsCompleted,
    int? durationSecondsCompleted,
    bool completed = true,
  }) async {
    final id = _uuid.v4();
    await _db.into(_db.workoutSessionExercises).insert(
          WorkoutSessionExercisesCompanion.insert(
            id: id,
            sessionId: sessionId,
            exerciseId: exerciseId,
            setsCompleted: Value(setsCompleted),
            repsCompleted: Value(repsCompleted),
            durationSecondsCompleted: Value(durationSecondsCompleted),
            completed: Value(completed),
          ),
        );
  }

  /// §11: never marks an unfinished workout as fully completed unless the
  /// user confirms — [status] is 'completed' only when the caller (the
  /// Workout Completion screen, after the user confirms) passes it, and
  /// 'abandoned' otherwise. Also logs the session into the existing
  /// activity log via [WellnessRepository.addActivity] so Health/Wellness
  /// overviews reflect it.
  Future<void> finishSession(String sessionId, {required String status, required Duration duration, String? notes}) async {
    await (_db.update(_db.workoutSessions)..where((t) => t.id.equals(sessionId))).write(
      WorkoutSessionsCompanion(
        completedAt: Value(DateTime.now()),
        durationSeconds: Value(duration.inSeconds),
        status: Value(status),
        notes: Value(notes),
      ),
    );
    if (status == 'completed' && duration.inMinutes > 0) {
      await _wellnessRepository.addActivity(type: 'workout', durationMinutes: duration.inMinutes);
    }
  }

  Future<List<WorkoutSessionExercise>> listSessionExercises(String sessionId) {
    return (_db.select(_db.workoutSessionExercises)..where((t) => t.sessionId.equals(sessionId))).get();
  }

  Future<List<WorkoutSession>> listSessionHistory({int limit = 50}) {
    return (_db.select(_db.workoutSessions)
          ..where((t) => t.status.isNotValue('in_progress'))
          ..orderBy([(t) => OrderingTerm.desc(t.startedAt)])
          ..limit(limit))
        .get();
  }

  /// Fitness Progress (§12): real totals from recorded sessions only,
  /// grouped by ISO week, for the last [weeks] weeks — never fabricated.
  Future<Map<DateTime, int>> weeklyExerciseMinutes({int weeks = 8}) async {
    final sessions = await (_db.select(_db.workoutSessions)..where((t) => t.status.equals('completed'))).get();
    final now = DateTime.now();
    final result = <DateTime, int>{};
    for (var i = weeks - 1; i >= 0; i--) {
      final weekStart = _startOfWeek(now.subtract(Duration(days: 7 * i)));
      result[weekStart] = 0;
    }
    for (final s in sessions) {
      if (s.durationSeconds == null) continue;
      final weekStart = _startOfWeek(s.startedAt);
      if (result.containsKey(weekStart)) {
        result[weekStart] = result[weekStart]! + (s.durationSeconds! ~/ 60);
      }
    }
    return result;
  }

  DateTime _startOfWeek(DateTime d) {
    final date = DateTime(d.year, d.month, d.day);
    return date.subtract(Duration(days: date.weekday - 1));
  }
}
