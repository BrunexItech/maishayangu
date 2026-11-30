import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/planner/domain/planner_enums.dart';

void main() {
  group('PlannerRecurrence JSON round-trip (matches backend domain.ts exactly)', () {
    test('daily', () {
      final json = const PlannerRecurrenceDaily().toJson();
      expect(json, {'type': 'daily'});
      expect(PlannerRecurrence.fromJson(json), isA<PlannerRecurrenceDaily>());
    });

    test('weekly', () {
      final json = const PlannerRecurrenceWeekly([1, 3, 5]).toJson();
      expect(json, {'type': 'weekly', 'days': [1, 3, 5]});
      final parsed = PlannerRecurrence.fromJson(json) as PlannerRecurrenceWeekly;
      expect(parsed.days, [1, 3, 5]);
    });

    test('monthly', () {
      final json = const PlannerRecurrenceMonthly(15).toJson();
      expect(json, {'type': 'monthly', 'dayOfMonth': 15});
      final parsed = PlannerRecurrence.fromJson(json) as PlannerRecurrenceMonthly;
      expect(parsed.dayOfMonth, 15);
    });

    test('everyNDays', () {
      final json = const PlannerRecurrenceEveryNDays(3).toJson();
      expect(json, {'type': 'everyNDays', 'n': 3});
      final parsed = PlannerRecurrence.fromJson(json) as PlannerRecurrenceEveryNDays;
      expect(parsed.n, 3);
    });
  });

  group('TaskPriority/TaskStatus JSON mapping', () {
    test('round-trips every priority value', () {
      for (final p in TaskPriority.values) {
        expect(TaskPriorityJson.fromValue(p.value), p);
      }
    });

    test('round-trips every status value', () {
      for (final s in TaskStatus.values) {
        expect(TaskStatusJson.fromValue(s.value), s);
      }
    });

    test('defaults to normal/pending for unrecognized values', () {
      expect(TaskPriorityJson.fromValue('nonsense'), TaskPriority.normal);
      expect(TaskStatusJson.fromValue('nonsense'), TaskStatus.pending);
    });
  });
}
