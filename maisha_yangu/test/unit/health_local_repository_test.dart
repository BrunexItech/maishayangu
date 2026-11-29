import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/core/database/app_database.dart';
import 'package:maisha_yangu/features/health/data/health_local_repository.dart';
import 'package:maisha_yangu/features/health/domain/hypertension_risk.dart';

void main() {
  late AppDatabase db;
  late HealthLocalRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = HealthLocalRepository(db);
  });

  tearDown(() async => db.close());

  group('risk assessments (§9: never edited in place, versioned)', () {
    test('saveRiskAssessment stores inputs/result and listRiskAssessments returns them newest first', () async {
      const inputsA = RiskFactorInputs(ageYears: 30, recentBpBand: 'typical', heightCm: 170, weightKg: 65);
      final resultA = assessHypertensionRisk(inputsA);
      await repo.saveRiskAssessment(inputsA, resultA);

      await Future<void>.delayed(const Duration(seconds: 1, milliseconds: 100));

      const inputsB = RiskFactorInputs(ageYears: 50, recentBpBand: 'high', heightCm: 170, weightKg: 90, smokes: true);
      final resultB = assessHypertensionRisk(inputsB);
      await repo.saveRiskAssessment(inputsB, resultB);

      final rows = await repo.listRiskAssessments();
      expect(rows, hasLength(2));
      expect(repo.decodeResult(rows.first).level, resultB.level);
      expect(rows.first.assessmentVersion, kRiskModelVersion);
    });

    test('a second assessment never overwrites or mutates the first', () async {
      const inputsA = RiskFactorInputs(ageYears: 30, recentBpBand: 'typical', heightCm: 170, weightKg: 65);
      await repo.saveRiskAssessment(inputsA, assessHypertensionRisk(inputsA));
      const inputsB = RiskFactorInputs(ageYears: 60, recentBpBand: 'high', heightCm: 170, weightKg: 95, smokes: true, familyHistoryHypertension: true);
      await repo.saveRiskAssessment(inputsB, assessHypertensionRisk(inputsB));

      final rows = await repo.listRiskAssessments();
      expect(rows, hasLength(2));
      final levels = rows.map((r) => repo.decodeResult(r).level).toList();
      expect(levels, contains(RiskLevel.lower));
      expect(levels, contains(RiskLevel.higher));
    });
  });

  group('health actions / completions (§7 action plan progress)', () {
    test('a newly created action has no completions and is listed as active', () async {
      final id = await repo.createAction(actionType: 'custom', title: 'Walk daily', frequency: 'daily');
      final actions = await repo.listActions();
      expect(actions.single.id, id);
      expect(await repo.completionsInCurrentPeriod(id, 'daily'), 0);
    });

    test('marking an action complete is reflected in completionsInCurrentPeriod', () async {
      final id = await repo.createAction(actionType: 'custom', title: 'Walk daily', frequency: 'daily');
      await repo.markActionCompleted(id);
      expect(await repo.completionsInCurrentPeriod(id, 'daily'), 1);
    });

    test('deleteAction removes the action and its completion rows', () async {
      final id = await repo.createAction(actionType: 'custom', title: 'Walk daily', frequency: 'daily');
      await repo.markActionCompleted(id);
      await repo.deleteAction(id);
      expect(await repo.listActions(), isEmpty);
      expect(await repo.listCompletions(id), isEmpty);
    });

    test('updateActionStatus moves an action out of the active list', () async {
      final id = await repo.createAction(actionType: 'custom', title: 'Walk daily', frequency: 'daily');
      await repo.updateActionStatus(id, 'completed');
      expect(await repo.listActions(), isEmpty);
      expect(await repo.listActions(activeOnly: false), hasLength(1));
    });
  });

  group('preferences (height + reminder toggles)', () {
    test('getPreferences returns sensible defaults before anything is saved', () async {
      final prefs = await repo.getPreferences();
      expect(prefs.heightCm, isNull);
      expect(prefs.reminderPreferencesJson, '{}');
    });

    test('savePreferences persists and getPreferences reads it back', () async {
      await repo.savePreferences(heightCm: 172.5);
      final prefs = await repo.getPreferences();
      expect(prefs.heightCm, 172.5);
    });
  });

  group('pulse cache (bridges the backend having no pulse field)', () {
    test('cachePulse then getPulse round-trips', () async {
      await repo.cachePulse('m1', 72);
      expect(await repo.getPulse('m1'), 72);
    });

    test('getPulsesFor returns only the requested, cached ids', () async {
      await repo.cachePulse('m1', 72);
      await repo.cachePulse('m2', 80);
      final pulses = await repo.getPulsesFor(['m1', 'm3']);
      expect(pulses, {'m1': 72});
    });
  });
}
