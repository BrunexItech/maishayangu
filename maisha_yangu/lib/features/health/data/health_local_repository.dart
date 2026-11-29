import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/app_database.dart';
import '../domain/hypertension_risk.dart';

const _uuid = Uuid();

/// Local-only data for this module that has nowhere else to live: risk
/// assessments (never edited in place, see [HealthRiskAssessments]'s doc
/// comment), the Prevention Plan's actions/completions, and the single
/// preferences row (height + reminder toggles) — same pattern as
/// [CycleRepository]'s preferences table.
class HealthLocalRepository {
  HealthLocalRepository(this._db);
  final AppDatabase _db;

  // --- Risk assessments ---

  Future<String> saveRiskAssessment(RiskFactorInputs inputs, RiskAssessmentResult result) async {
    final id = _uuid.v4();
    await _db.into(_db.healthRiskAssessments).insert(
          HealthRiskAssessmentsCompanion.insert(
            id: id,
            assessmentVersion: kRiskModelVersion,
            inputsJson: jsonEncode(inputs.toJson()),
            resultJson: jsonEncode(result.toJson()),
          ),
        );
    return id;
  }

  Future<List<HealthRiskAssessment>> listRiskAssessments() {
    return (_db.select(_db.healthRiskAssessments)..orderBy([(t) => OrderingTerm.desc(t.assessmentDate)])).get();
  }

  Future<HealthRiskAssessment?> getLatestRiskAssessment() async {
    final rows = await listRiskAssessments();
    return rows.isEmpty ? null : rows.first;
  }

  RiskFactorInputs decodeInputs(HealthRiskAssessment row) =>
      RiskFactorInputs.fromJson(jsonDecode(row.inputsJson) as Map<String, dynamic>);

  RiskAssessmentResult decodeResult(HealthRiskAssessment row) =>
      RiskAssessmentResult.fromJson(jsonDecode(row.resultJson) as Map<String, dynamic>, decodeInputs(row));

  // --- Health actions (Prevention Plan) ---

  Future<String> createAction({
    required String actionType,
    required String title,
    String? description,
    required String frequency,
    String? target,
    String? linkedGoalId,
  }) async {
    final id = _uuid.v4();
    await _db.into(_db.healthActions).insert(
          HealthActionsCompanion.insert(
            id: id,
            actionType: actionType,
            title: title,
            description: Value(description),
            frequency: frequency,
            target: Value(target),
            linkedGoalId: Value(linkedGoalId),
          ),
        );
    return id;
  }

  Future<List<HealthAction>> listActions({bool activeOnly = true}) {
    final query = _db.select(_db.healthActions);
    if (activeOnly) {
      query.where((t) => t.status.equals('active'));
    }
    query.orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return query.get();
  }

  Future<void> updateActionStatus(String id, String status) {
    return (_db.update(_db.healthActions)..where((t) => t.id.equals(id)))
        .write(HealthActionsCompanion(status: Value(status), updatedAt: Value(DateTime.now())));
  }

  Future<void> deleteAction(String id) async {
    await (_db.delete(_db.healthActionCompletions)..where((t) => t.actionId.equals(id))).go();
    await (_db.delete(_db.healthActions)..where((t) => t.id.equals(id))).go();
  }

  Future<void> markActionCompleted(String actionId) {
    return _db.into(_db.healthActionCompletions).insert(
          HealthActionCompletionsCompanion.insert(id: _uuid.v4(), actionId: actionId),
        );
  }

  Future<List<HealthActionCompletion>> listCompletions(String actionId) {
    return (_db.select(_db.healthActionCompletions)
          ..where((t) => t.actionId.equals(actionId))
          ..orderBy([(t) => OrderingTerm.desc(t.completedAt)]))
        .get();
  }

  /// Completions within [frequency]'s current period (today for daily,
  /// this ISO week for weekly, this calendar month for monthly) — used to
  /// show "done for this period" vs a lifetime count.
  Future<int> completionsInCurrentPeriod(String actionId, String frequency) async {
    final all = await listCompletions(actionId);
    final now = DateTime.now();
    return all.where((c) {
      switch (frequency) {
        case 'daily':
          return c.completedAt.year == now.year && c.completedAt.month == now.month && c.completedAt.day == now.day;
        case 'weekly':
          final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
          final startOfDay = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
          return c.completedAt.isAfter(startOfDay) || c.completedAt.isAtSameMomentAs(startOfDay);
        case 'monthly':
          return c.completedAt.year == now.year && c.completedAt.month == now.month;
        default:
          return true;
      }
    }).length;
  }

  // --- Preferences (height + reminder toggles) ---

  static const _preferencesRowId = 'local';

  Future<HealthPreferencesTableData> getPreferences() async {
    final existing =
        await (_db.select(_db.healthPreferencesTable)..where((t) => t.id.equals(_preferencesRowId))).getSingleOrNull();
    if (existing != null) return existing;
    return HealthPreferencesTableData(
      id: _preferencesRowId,
      heightCm: null,
      reminderPreferencesJson: '{}',
      updatedAt: DateTime.now(),
    );
  }

  Future<void> savePreferences({double? heightCm, String? reminderPreferencesJson}) async {
    final existing =
        await (_db.select(_db.healthPreferencesTable)..where((t) => t.id.equals(_preferencesRowId))).getSingleOrNull();
    final companion = HealthPreferencesTableCompanion(
      id: const Value(_preferencesRowId),
      heightCm: Value(heightCm ?? existing?.heightCm),
      reminderPreferencesJson: Value(reminderPreferencesJson ?? existing?.reminderPreferencesJson ?? '{}'),
      updatedAt: Value(DateTime.now()),
    );
    if (existing != null) {
      await (_db.update(_db.healthPreferencesTable)..where((t) => t.id.equals(_preferencesRowId))).write(companion);
    } else {
      await _db.into(_db.healthPreferencesTable).insert(companion);
    }
  }

  // --- Pulse cache (bridges the backend's lack of a pulse field) ---

  Future<void> cachePulse(String measurementId, int pulseBpm) {
    return _db.into(_db.healthPulseCache).insertOnConflictUpdate(
          HealthPulseCacheCompanion.insert(measurementId: measurementId, pulseBpm: pulseBpm),
        );
  }

  Future<int?> getPulse(String measurementId) async {
    final row = await (_db.select(_db.healthPulseCache)..where((t) => t.measurementId.equals(measurementId)))
        .getSingleOrNull();
    return row?.pulseBpm;
  }

  Future<Map<String, int>> getPulsesFor(List<String> measurementIds) async {
    if (measurementIds.isEmpty) return {};
    final rows = await (_db.select(_db.healthPulseCache)..where((t) => t.measurementId.isIn(measurementIds))).get();
    return {for (final r in rows) r.measurementId: r.pulseBpm};
  }
}
