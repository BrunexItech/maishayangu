import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/core/database/app_database.dart';
import 'package:maisha_yangu/features/cycle/data/cycle_repository.dart';

void main() {
  late AppDatabase db;
  late CycleRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = CycleRepository(db);
  });

  tearDown(() async => db.close());

  test('logs a period and lists it back, newest first', () async {
    await repo.logPeriodStart(DateTime(2026, 1, 1));
    await repo.logPeriodStart(DateTime(2026, 2, 1));

    final logs = await repo.listCycleLogs();
    expect(logs, hasLength(2));
    expect(logs.first.periodStart, DateTime(2026, 2, 1));
  });

  test('setting flow for a day never changes periodStart (§8 rule 6: never silently move logged dates)', () async {
    final id = await repo.logPeriodStart(DateTime(2026, 1, 1));
    await repo.setFlowForDay(id, DateTime(2026, 1, 1), 'heavy');
    await repo.setFlowForDay(id, DateTime(2026, 1, 2), 'medium');

    final logs = await repo.listCycleLogs();
    expect(logs.single.periodStart, DateTime(2026, 1, 1));
    expect(logs.single.flowByDayJson, contains('heavy'));
    expect(logs.single.flowByDayJson, contains('medium'));
  });

  test('getPrediction needs 2+ completed cycles, derived from consecutive period starts', () async {
    // A "completed cycle" is the gap between two period starts — 2 period
    // logs give only 1 completed cycle; 2 completed cycles need 3 logs.
    await repo.logPeriodStart(DateTime(2026, 1, 1));
    final withOneLog = await repo.getPrediction();
    expect(withOneLog.hasEnoughData, isFalse);

    await repo.logPeriodStart(DateTime(2026, 1, 29)); // 1 completed cycle (28 days) — still not enough
    final withOneCompletedCycle = await repo.getPrediction();
    expect(withOneCompletedCycle.hasEnoughData, isFalse);

    await repo.logPeriodStart(DateTime(2026, 2, 26)); // 2nd completed cycle (28 days) — now enough
    final withTwoCompletedCycles = await repo.getPrediction();
    expect(withTwoCompletedCycles.hasEnoughData, isTrue);
    expect(withTwoCompletedCycles.averageLengthDays, 28.0);
  });

  test('deleteAllCycleData removes everything (§8: deletion removes all cycle data)', () async {
    final id = await repo.logPeriodStart(DateTime(2026, 1, 1));
    await repo.addSymptom(id, 'cramps');

    await repo.deleteAllCycleData();

    expect(await repo.listCycleLogs(), isEmpty);
    final symptoms = await db.select(db.cycleSymptoms).get();
    expect(symptoms, isEmpty);
  });

  group('§5/§11/§14: logPeriod/updatePeriod/deletePeriod', () {
    test('logPeriod stores notes and an optional end date', () async {
      final id = await repo.logPeriod(start: DateTime(2026, 1, 1), end: DateTime(2026, 1, 5), notes: 'light flow');
      final logs = await repo.listCycleLogs();
      expect(logs.single.id, id);
      expect(logs.single.periodEnd, DateTime(2026, 1, 5));
      expect(logs.single.notes, 'light flow');
    });

    test('updatePeriod can clear an end date back to ongoing', () async {
      final id = await repo.logPeriod(start: DateTime(2026, 1, 1), end: DateTime(2026, 1, 5));
      await repo.updatePeriod(id, clearEnd: true);
      final logs = await repo.listCycleLogs();
      expect(logs.single.periodEnd, isNull);
    });

    test('deletePeriod removes the period and its daily flow rows', () async {
      final id = await repo.logPeriod(start: DateTime(2026, 1, 1), end: DateTime(2026, 1, 3));
      await repo.setDailyFlow(id, DateTime(2026, 1, 1), 'heavy');

      await repo.deletePeriod(id);

      expect(await repo.listCycleLogs(), isEmpty);
      expect(await repo.listDailyFlows(id), isEmpty);
    });
  });

  group('§16.2 setDailyFlow: upserts by (cycleLogId, date)', () {
    test('logging the same day twice edits in place rather than duplicating', () async {
      final id = await repo.logPeriod(start: DateTime(2026, 1, 1));
      await repo.setDailyFlow(id, DateTime(2026, 1, 1), 'light');
      await repo.setDailyFlow(id, DateTime(2026, 1, 1), 'heavy');

      final flows = await repo.listDailyFlows(id);
      expect(flows, hasLength(1));
      expect(flows.single.flowIntensity, 'heavy');
    });
  });

  group('§16.3 symptom records: date-first, period-optional', () {
    test('a symptom can be logged with no associated period', () async {
      final id = await repo.addSymptomRecord(date: DateTime(2026, 1, 1), symptom: 'cramps', category: 'physical');
      final symptoms = await repo.listSymptomsForDate(DateTime(2026, 1, 1));
      expect(symptoms.single.id, id);
      expect(symptoms.single.cycleLogId, isNull);
    });
  });

  group('§16.4 daily check-ins: one per calendar day', () {
    test('setCheckInForDate upserts rather than duplicating', () async {
      await repo.setCheckInForDate(DateTime(2026, 1, 1), mood: 'good');
      await repo.setCheckInForDate(DateTime(2026, 1, 1), mood: 'great');

      final checkIn = await repo.getCheckInForDate(DateTime(2026, 1, 1));
      expect(checkIn!.mood, 'great');
    });
  });

  group('§16.5 preferences: a single local row', () {
    test('getPreferences returns sensible defaults before anything is saved', () async {
      final prefs = await repo.getPreferences();
      expect(prefs.typicalCycleLengthDays, isNull);
      expect(prefs.reminderPreferencesJson, '{}');
    });

    test('savePreferences persists and getPreferences reads it back', () async {
      await repo.savePreferences(typicalCycleLengthDays: 30, typicalPeriodDurationDays: 6);
      final prefs = await repo.getPreferences();
      expect(prefs.typicalCycleLengthDays, 30);
      expect(prefs.typicalPeriodDurationDays, 6);
    });
  });

  group('§10.1/§4.3 repository-level convenience calculations', () {
    test('getCycleStatistics reflects the full logged history', () async {
      await repo.logPeriodStart(DateTime(2026, 1, 1));
      await repo.logPeriodStart(DateTime(2026, 1, 29));
      final stats = await repo.getCycleStatistics();
      expect(stats.hasCycleLengthData, isTrue);
      expect(stats.averageCycleLengthDays, 28.0);
    });

    test('getCyclePhaseInfo is null until a period is logged', () async {
      expect(await repo.getCyclePhaseInfo(), isNull);
      await repo.logPeriodStart(DateTime(2026, 1, 1));
      expect(await repo.getCyclePhaseInfo(), isNotNull);
    });
  });
}
