import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/core/auth/secure_token_store.dart';
import 'package:maisha_yangu/core/database/app_database.dart';
import 'package:maisha_yangu/core/network/api_client.dart';
import 'package:maisha_yangu/features/fitness/data/fitness_repository.dart';
import 'package:maisha_yangu/features/wellness/data/wellness_repository.dart';

void main() {
  late AppDatabase db;
  late FitnessRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    // ApiClient is only actually invoked by finishSession's completed
    // branch when duration.inMinutes > 0 — every test below keeps that
    // false, so this never makes a real network call.
    repo = FitnessRepository(db, WellnessRepository(ApiClient(SecureTokenStore())));
  });

  tearDown(() async => db.close());

  group('workout plans (§9 Workout Plan Builder)', () {
    test('createPlan then addExerciseToPlan round-trips via listPlanExercises', () async {
      final planId = await repo.createPlan(name: 'Morning Routine');
      await repo.addExerciseToPlan(planId, exerciseId: 'bodyweight_squat', sets: 3, reps: 12);
      final exercises = await repo.listPlanExercises(planId);
      expect(exercises.single.exerciseId, 'bodyweight_squat');
      expect(exercises.single.sets, 3);
    });

    test('duplicatePlan copies exercises into a new plan', () async {
      final planId = await repo.createPlan(name: 'Original');
      await repo.addExerciseToPlan(planId, exerciseId: 'plank', durationSeconds: 30);
      final copyId = await repo.duplicatePlan(planId);
      final copyExercises = await repo.listPlanExercises(copyId);
      expect(copyExercises.single.exerciseId, 'plank');
      expect(copyId, isNot(planId));
    });

    test('deletePlan removes the plan and its exercises', () async {
      final planId = await repo.createPlan(name: 'To delete');
      await repo.addExerciseToPlan(planId, exerciseId: 'plank');
      await repo.deletePlan(planId);
      expect(await repo.listPlans(), isEmpty);
      expect(await repo.listPlanExercises(planId), isEmpty);
    });
  });

  group('workout sessions (§10/§11: never silently mark unfinished as completed)', () {
    test('finishSession with status abandoned does not count as completed in history', () async {
      final sessionId = await repo.startSession();
      await repo.finishSession(sessionId, status: 'abandoned', duration: Duration.zero);
      final history = await repo.listSessionHistory();
      expect(history.single.status, 'abandoned');
    });

    test('finishSession with a zero-minute duration does not call into Wellness (no crash without a real ApiClient)', () async {
      final sessionId = await repo.startSession();
      await repo.finishSession(sessionId, status: 'completed', duration: const Duration(seconds: 30));
      final session = await repo.getSession(sessionId);
      expect(session.status, 'completed');
      expect(session.durationSeconds, 30);
    });

    test('recordExerciseCompletion is reflected in listSessionExercises', () async {
      final sessionId = await repo.startSession();
      await repo.recordExerciseCompletion(sessionId, exerciseId: 'push_up', repsCompleted: 10);
      final exercises = await repo.listSessionExercises(sessionId);
      expect(exercises.single.completed, isTrue);
      expect(exercises.single.repsCompleted, 10);
    });
  });

  group('weeklyExerciseMinutes (§12 fitness progress: real totals only)', () {
    test('returns zero for every week when there is no completed session', () async {
      final result = await repo.weeklyExerciseMinutes(weeks: 2);
      expect(result.values.every((v) => v == 0), isTrue);
    });
  });

  group('fitness profile (§5 assessment, optional/skippable)', () {
    test('getProfile returns sensible defaults before anything is saved', () async {
      final profile = await repo.getProfile();
      expect(profile.goal, isNull);
      expect(profile.equipmentJson, '[]');
    });

    test('saveProfile persists and getProfile reads it back', () async {
      await repo.saveProfile(goal: 'strength', equipment: ['dumbbells']);
      final profile = await repo.getProfile();
      expect(profile.goal, 'strength');
      expect(repo.decodeList(profile.equipmentJson), ['dumbbells']);
    });
  });
}
