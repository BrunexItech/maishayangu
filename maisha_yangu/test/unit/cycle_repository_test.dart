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
}
