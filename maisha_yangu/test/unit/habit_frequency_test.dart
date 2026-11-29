import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/features/habits/domain/habit_frequency.dart';

void main() {
  final anchor = DateTime(2026, 1, 1); // a Thursday

  group('HabitFrequency.isScheduledOn (§16: never treat unscheduled days as missed)', () {
    test('daily is scheduled every day', () {
      const freq = HabitFrequency.daily();
      expect(freq.isScheduledOn(DateTime(2026, 1, 5), anchor: anchor), isTrue);
      expect(freq.isScheduledOn(DateTime(2026, 2, 20), anchor: anchor), isTrue);
    });

    test('timesPerWeek has no fixed days — every day counts toward the weekly target', () {
      final freq = HabitFrequency.timesPerWeek(3);
      expect(freq.isScheduledOn(DateTime(2026, 1, 2), anchor: anchor), isTrue);
      expect(freq.isScheduledOn(DateTime(2026, 1, 6), anchor: anchor), isTrue);
    });

    test('specificDays only matches the chosen weekdays', () {
      // 2026-01-01 is a Thursday (weekday=4 -> backend day 4); 2026-01-03 is Saturday (backend day 6).
      final freq = HabitFrequency.specificDays([4]);
      expect(freq.isScheduledOn(DateTime(2026, 1, 1), anchor: anchor), isTrue);
      expect(freq.isScheduledOn(DateTime(2026, 1, 3), anchor: anchor), isFalse);
    });

    test('everyNDays is anchored to the habit creation date', () {
      final freq = HabitFrequency.everyNDays(3);
      expect(freq.isScheduledOn(anchor, anchor: anchor), isTrue); // day 0
      expect(freq.isScheduledOn(anchor.add(const Duration(days: 3)), anchor: anchor), isTrue); // day 3
      expect(freq.isScheduledOn(anchor.add(const Duration(days: 1)), anchor: anchor), isFalse); // day 1
      expect(freq.isScheduledOn(anchor.add(const Duration(days: 2)), anchor: anchor), isFalse); // day 2
    });

    test('everyNDays never matches before the anchor date', () {
      final freq = HabitFrequency.everyNDays(2);
      expect(freq.isScheduledOn(anchor.subtract(const Duration(days: 2)), anchor: anchor), isFalse);
    });
  });

  group('HabitFrequency JSON round-trip (matches backend schemas.ts exactly)', () {
    test('daily', () {
      final json = const HabitFrequency.daily().toJson();
      expect(json, {'type': 'daily'});
      expect(HabitFrequency.fromJson(json).type, HabitFrequencyType.daily);
    });

    test('timesPerWeek', () {
      final json = HabitFrequency.timesPerWeek(5).toJson();
      expect(json, {'type': 'timesPerWeek', 'count': 5});
      expect(HabitFrequency.fromJson(json).count, 5);
    });

    test('specificDays', () {
      final json = HabitFrequency.specificDays([1, 3, 5]).toJson();
      expect(json, {'type': 'specificDays', 'days': [1, 3, 5]});
      expect(HabitFrequency.fromJson(json).days, [1, 3, 5]);
    });

    test('everyNDays', () {
      final json = HabitFrequency.everyNDays(4).toJson();
      expect(json, {'type': 'everyNDays', 'n': 4});
      expect(HabitFrequency.fromJson(json).n, 4);
    });
  });
}
