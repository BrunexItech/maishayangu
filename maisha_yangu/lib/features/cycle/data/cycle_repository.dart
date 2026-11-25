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
          cycleLogId: cycleLogId,
          symptom: symptom,
          severity: Value(severity),
          notes: Value(notes),
        ));
  }

  Future<List<CycleLog>> listCycleLogs() {
    return (_db.select(_db.cycleLogs)..orderBy([(t) => OrderingTerm.desc(t.periodStart)])).get();
  }

  Future<void> deleteAllCycleData() async {
    await _db.delete(_db.cycleSymptoms).go();
    await _db.delete(_db.cycleLogs).go();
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
}
