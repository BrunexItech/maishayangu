import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/core/database/app_database.dart';
import 'package:maisha_yangu/features/habits/data/habits_local_repository.dart';

void main() {
  late AppDatabase db;
  late HabitsLocalRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = HabitsLocalRepository(db);
  });

  tearDown(() async => db.close());

  group('routine execution (§11: pause/resume survive a restart)', () {
    test('startExecution then getActiveExecution finds it while in progress', () async {
      final id = await repo.startExecution('routine-1');
      final active = await repo.getActiveExecution('routine-1');
      expect(active!.id, id);
      expect(active.currentStepIndex, 0);
      expect(active.status, 'in_progress');
    });

    test('updateExecutionStep persists the current step', () async {
      final id = await repo.startExecution('routine-1');
      await repo.updateExecutionStep(id, 2);
      final active = await repo.getActiveExecution('routine-1');
      expect(active!.currentStepIndex, 2);
    });

    test('finishExecution with completed status removes it from the active lookup', () async {
      final id = await repo.startExecution('routine-1');
      await repo.finishExecution(id, status: 'completed');
      expect(await repo.getActiveExecution('routine-1'), isNull);
      final completed = await repo.listCompletedExecutions('routine-1');
      expect(completed.single.id, id);
    });

    test('an abandoned execution never counts as completed', () async {
      final id = await repo.startExecution('routine-1');
      await repo.finishExecution(id, status: 'abandoned');
      expect(await repo.listCompletedExecutions('routine-1'), isEmpty);
    });
  });

  group('reminders (shared by habits and routines)', () {
    test('getReminder returns null before anything is saved', () async {
      expect(await repo.getReminder('habit', 'h1'), isNull);
    });

    test('saveReminder persists and getReminder reads it back', () async {
      await repo.saveReminder('habit', 'h1', enabled: true, hour: 7, minute: 30, repeatDays: [1, 3, 5]);
      final reminder = await repo.getReminder('habit', 'h1');
      expect(reminder!.enabled, isTrue);
      expect(reminder.hour, 7);
      expect(reminder.minute, 30);
    });

    test('listReminders only returns enabled reminders for the given entity type', () async {
      await repo.saveReminder('habit', 'h1', enabled: true, hour: 8, minute: 0);
      await repo.saveReminder('habit', 'h2', enabled: false, hour: 9, minute: 0);
      await repo.saveReminder('routine', 'r1', enabled: true, hour: 6, minute: 0);

      final habitReminders = await repo.listReminders('habit');
      expect(habitReminders, hasLength(1));
      expect(habitReminders.single.entityId, 'h1');
    });
  });
}
