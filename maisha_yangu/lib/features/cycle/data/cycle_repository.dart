import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/app_database.dart';
import '../domain/cycle_prediction.dart';

const _uuid = Uuid();

/// §8: entirely local — no server call anywhere in this file. Deletion
/// removes all cycle data outright (§8: "Deletion removes all cycle data,
/// including backups, within the retention policy" — there is no backup
/// yet, so deleting the local row is the whole story today).
class CycleRepository {
  CycleRepository(this._db);
  final AppDatabase _db;

  Future<String> logPeriodStart(DateTime periodStart) async {
    final id = _uuid.v4();
    await _db.into(_db.cycleLogs).insert(CycleLogsCompanion.insert(id: id, periodStart: periodStart));
    return id;
  }

  Future<void> logPeriodEnd(String cycleLogId, DateTime periodEnd) {
    return (_db.update(_db.cycleLogs)..where((t) => t.id.equals(cycleLogId)))
        .write(CycleLogsCompanion(periodEnd: Value(periodEnd)));
  }

  /// §8: "Recompute whenever the user edits past data; never silently move
  /// logged dates" — editing a flow entry never touches periodStart/periodEnd.
  Future<void> setFlowForDay(String cycleLogId, DateTime day, String flowLevel) async {
    final row = await (_db.select(_db.cycleLogs)..where((t) => t.id.equals(cycleLogId))).getSingle();
    final flowMap = Map<String, dynamic>.from(jsonDecode(row.flowByDayJson) as Map);
    flowMap[day.toIso8601String().substring(0, 10)] = flowLevel;
    await (_db.update(_db.cycleLogs)..where((t) => t.id.equals(cycleLogId)))
        .write(CycleLogsCompanion(flowByDayJson: Value(jsonEncode(flowMap))));
  }

  Future<void> addSymptom(String cycleLogId, String symptom, {String? severity, String? notes}) {
    return _db.into(_db.cycleSymptoms).insert(CycleSymptomsCompanion.insert(
          id: _uuid.v4(),
          cycleLogId: Value(cycleLogId),
          symptom: symptom,
          severity: Value(severity),
          notes: Value(notes),
        ));
  }

  Future<List<CycleLog>> listCycleLogs() {
    return (_db.select(_db.cycleLogs)..orderBy([(t) => OrderingTerm.desc(t.periodStart)])).get();
  }

  Future<List<PeriodRange>> listPeriodRanges() async {
    final logs = await listCycleLogs();
    return logs.map((l) => PeriodRange(start: l.periodStart, end: l.periodEnd)).toList();
  }

  Future<void> deleteAllCycleData() async {
    await _db.delete(_db.cycleDailyFlows).go();
    await _db.delete(_db.cycleSymptoms).go();
    await _db.delete(_db.cycleCheckIns).go();
    await _db.delete(_db.cycleLogs).go();
  }

  // --- Screen 2/11: creating, editing and deleting a single period record ---

  /// §5.7: the caller (UI) checks [findOverlappingPeriod] against
  /// [listPeriodRanges] first and surfaces a confirmation step; this method
  /// itself never silently merges or rejects — it is the "yes, save it
  /// anyway" path.
  Future<String> logPeriod({required DateTime start, DateTime? end, String? notes}) async {
    final id = _uuid.v4();
    await _db.into(_db.cycleLogs).insert(CycleLogsCompanion.insert(
          id: id,
          periodStart: start,
          periodEnd: Value(end),
          notes: Value(notes),
        ));
    return id;
  }

  Future<void> updatePeriod(String cycleLogId, {DateTime? start, DateTime? end, bool clearEnd = false, String? notes}) {
    return (_db.update(_db.cycleLogs)..where((t) => t.id.equals(cycleLogId))).write(CycleLogsCompanion(
      periodStart: start != null ? Value(start) : const Value.absent(),
      periodEnd: clearEnd ? const Value(null) : (end != null ? Value(end) : const Value.absent()),
      notes: notes != null ? Value(notes) : const Value.absent(),
    ));
  }

  /// §11.5/§14.3: deletion requires the caller to have already confirmed
  /// with the user; this removes the period and everything logged under it
  /// (daily flow rows) so no orphaned rows survive — there is no foreign-key
  /// cascade configured on this database, so it is done explicitly here.
  Future<void> deletePeriod(String cycleLogId) async {
    await (_db.delete(_db.cycleDailyFlows)..where((t) => t.cycleLogId.equals(cycleLogId))).go();
    await (_db.update(_db.cycleSymptoms)..where((t) => t.cycleLogId.equals(cycleLogId)))
        .write(const CycleSymptomsCompanion(cycleLogId: Value(null)));
    await (_db.delete(_db.cycleLogs)..where((t) => t.id.equals(cycleLogId))).go();
  }

  // --- Screen 2/4/7: structured per-day flow (§16.2 DailyFlowRecord) ---

  /// Upserts by (cycleLogId, date) — logging the same day's flow twice edits
  /// it in place rather than creating a duplicate row.
  Future<void> setDailyFlow(String cycleLogId, DateTime date, String flowIntensity, {String? notes}) async {
    final day = DateTime(date.year, date.month, date.day);
    final existing = await (_db.select(_db.cycleDailyFlows)
          ..where((t) => t.cycleLogId.equals(cycleLogId) & t.date.equals(day)))
        .getSingleOrNull();
    if (existing != null) {
      await (_db.update(_db.cycleDailyFlows)..where((t) => t.id.equals(existing.id)))
          .write(CycleDailyFlowsCompanion(flowIntensity: Value(flowIntensity), notes: Value(notes)));
    } else {
      await _db.into(_db.cycleDailyFlows).insert(CycleDailyFlowsCompanion.insert(
            id: _uuid.v4(),
            cycleLogId: cycleLogId,
            date: day,
            flowIntensity: flowIntensity,
            notes: Value(notes),
          ));
    }
  }

  Future<List<CycleDailyFlow>> listDailyFlows(String cycleLogId) {
    return (_db.select(_db.cycleDailyFlows)
          ..where((t) => t.cycleLogId.equals(cycleLogId))
          ..orderBy([(t) => OrderingTerm.asc(t.date)]))
        .get();
  }

  // --- Screen 5: Symptoms & Body Signals (§16.3 SymptomRecord) ---

  Future<String> addSymptomRecord({
    required DateTime date,
    required String symptom,
    String category = 'physical',
    String? severity,
    String? notes,
    String? cycleLogId,
  }) async {
    final id = _uuid.v4();
    await _db.into(_db.cycleSymptoms).insert(CycleSymptomsCompanion.insert(
          id: id,
          date: Value(DateTime(date.year, date.month, date.day)),
          symptom: symptom,
          category: Value(category),
          severity: Value(severity),
          notes: Value(notes),
          cycleLogId: Value(cycleLogId),
        ));
    return id;
  }

  Future<void> deleteSymptomRecord(String id) {
    return (_db.delete(_db.cycleSymptoms)..where((t) => t.id.equals(id))).go();
  }

  Future<List<CycleSymptom>> listSymptomsForDate(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return (_db.select(_db.cycleSymptoms)..where((t) => t.date.equals(day))).get();
  }

  Future<List<CycleSymptom>> listAllSymptoms() {
    return (_db.select(_db.cycleSymptoms)..orderBy([(t) => OrderingTerm.desc(t.date)])).get();
  }

  // --- Screen 4: Daily Cycle Details check-in (§16.4 DailyCycleCheckIn) ---

  /// One check-in per calendar day — upserts by date.
  Future<void> setCheckInForDate(DateTime date, {String? mood, String? notes}) async {
    final day = DateTime(date.year, date.month, date.day);
    final existing = await (_db.select(_db.cycleCheckIns)..where((t) => t.date.equals(day))).getSingleOrNull();
    if (existing != null) {
      await (_db.update(_db.cycleCheckIns)..where((t) => t.id.equals(existing.id)))
          .write(CycleCheckInsCompanion(mood: Value(mood), notes: Value(notes)));
    } else {
      await _db.into(_db.cycleCheckIns).insert(CycleCheckInsCompanion.insert(
            id: _uuid.v4(),
            date: day,
            mood: Value(mood),
            notes: Value(notes),
          ));
    }
  }

  Future<CycleCheckIn?> getCheckInForDate(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return (_db.select(_db.cycleCheckIns)..where((t) => t.date.equals(day))).getSingleOrNull();
  }

  // --- Screen 9: Cycle Settings (§16.5 CyclePreferences) ---

  static const _preferencesRowId = 'local';

  Future<CyclePreferencesTableData> getPreferences() async {
    final existing = await (_db.select(_db.cyclePreferencesTable)..where((t) => t.id.equals(_preferencesRowId)))
        .getSingleOrNull();
    if (existing != null) return existing;
    return CyclePreferencesTableData(
      id: _preferencesRowId,
      typicalCycleLengthDays: null,
      typicalPeriodDurationDays: null,
      reminderPreferencesJson: '{}',
      predictionPreferencesJson: '{}',
      updatedAt: DateTime.now(),
    );
  }

  Future<void> savePreferences({
    int? typicalCycleLengthDays,
    int? typicalPeriodDurationDays,
    String? reminderPreferencesJson,
    String? predictionPreferencesJson,
  }) async {
    final existing = await (_db.select(_db.cyclePreferencesTable)..where((t) => t.id.equals(_preferencesRowId)))
        .getSingleOrNull();
    final companion = CyclePreferencesTableCompanion(
      id: const Value(_preferencesRowId),
      typicalCycleLengthDays: Value(typicalCycleLengthDays),
      typicalPeriodDurationDays: Value(typicalPeriodDurationDays),
      reminderPreferencesJson: Value(reminderPreferencesJson ?? existing?.reminderPreferencesJson ?? '{}'),
      predictionPreferencesJson: Value(predictionPreferencesJson ?? existing?.predictionPreferencesJson ?? '{}'),
      updatedAt: Value(DateTime.now()),
    );
    if (existing != null) {
      await (_db.update(_db.cyclePreferencesTable)..where((t) => t.id.equals(_preferencesRowId))).write(companion);
    } else {
      await _db.into(_db.cyclePreferencesTable).insert(companion);
    }
  }

  /// Completed cycles are consecutive logged periods — length is the gap
  /// between one period's start and the next one's start. The most recent
  /// period (if its end/next start isn't known yet) is excluded since it
  /// isn't "completed".
  Future<CyclePrediction> getPrediction() async {
    final logs = await listCycleLogs(); // newest first
    if (logs.length < 2) return predictNextCycle(const []);

    final chronological = logs.reversed.toList();
    final completed = <CompletedCycle>[];
    for (var i = 0; i < chronological.length - 1; i++) {
      final lengthDays = chronological[i + 1].periodStart.difference(chronological[i].periodStart).inDays;
      completed.add(CompletedCycle(periodStart: chronological[i].periodStart, lengthDays: lengthDays));
    }
    return predictNextCycle(completed);
  }

  /// §8 health flags: evaluated from the user's own history, never a
  /// single entry — "consistently" under/over range, never a one-off.
  Future<CycleHealthFlags> getHealthFlags() async {
    final logs = await listCycleLogs();
    if (logs.length < 3) return const CycleHealthFlags();

    final chronological = logs.reversed.toList();
    final lengths = <int>[];
    for (var i = 0; i < chronological.length - 1; i++) {
      lengths.add(chronological[i + 1].periodStart.difference(chronological[i].periodStart).inDays);
    }

    final outOfRangeCount = lengths.where((l) => l < 21 || l > 35).length;
    final cycleLengthOutOfRange = lengths.isNotEmpty && outOfRangeCount == lengths.length;

    final periodTooLong = chronological.any((log) {
      if (log.periodEnd == null) return false;
      return log.periodEnd!.difference(log.periodStart).inDays > 7;
    });

    final lastPeriodStart = chronological.last.periodStart;
    final noPeriodFor90Days = DateTime.now().difference(lastPeriodStart).inDays >= 90;

    return CycleHealthFlags(
      cycleLengthOutOfRange: cycleLengthOutOfRange,
      periodTooLong: periodTooLong,
      noPeriodFor90Days: noPeriodFor90Days,
    );
  }

  /// §10.1: real statistics from the user's full logged history (not the
  /// outlier-robust short window [getPrediction] uses for its estimate).
  Future<CycleStatistics> getCycleStatistics() async => computeCycleStatistics(await listPeriodRanges());

  /// §4.3/§15.2: today's phase and cycle-day position for the circular
  /// cycle wheel, combining the user's logged periods, prediction and any
  /// typical-length preferences they've set (§12.2).
  Future<CyclePhaseInfo?> getCyclePhaseInfo() async {
    final periods = await listPeriodRanges();
    final prediction = await getPrediction();
    final prefs = await getPreferences();
    return computeCyclePhaseInfo(
      today: DateTime.now(),
      loggedPeriods: periods,
      prediction: prediction,
      typicalCycleLengthDays: prefs.typicalCycleLengthDays,
      typicalPeriodDurationDays: prefs.typicalPeriodDurationDays,
    );
  }
}
