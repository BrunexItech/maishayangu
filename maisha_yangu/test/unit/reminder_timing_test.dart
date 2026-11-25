import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/core/notifications/reminder_timing.dart';

void main() {
  group('QuietHours (§12.4 default 21:00-07:00)', () {
    test('detects times inside the overnight window', () {
      const quiet = QuietHours();
      expect(quiet.contains(DateTime(2026, 11, 24, 22, 0)), isTrue);
      expect(quiet.contains(DateTime(2026, 11, 24, 2, 0)), isTrue);
      expect(quiet.contains(DateTime(2026, 11, 24, 6, 59)), isTrue);
    });

    test('excludes daytime hours', () {
      const quiet = QuietHours();
      expect(quiet.contains(DateTime(2026, 11, 24, 7, 0)), isFalse);
      expect(quiet.contains(DateTime(2026, 11, 24, 12, 0)), isFalse);
      expect(quiet.contains(DateTime(2026, 11, 24, 20, 59)), isFalse);
    });
  });

  group('computeReminderTime (§12.4: push past quiet hours, never silently drop)', () {
    test('keeps a reminder that falls in normal daytime hours unchanged', () {
      final dueAt = DateTime(2026, 12, 5, 18, 0); // 6pm
      final now = DateTime(2026, 11, 1);
      final result = computeReminderTime(dueAt: dueAt, offsetMinutes: 60, now: now); // -> 17:00
      expect(result, DateTime(2026, 12, 5, 17, 0));
    });

    test('pushes a late-night reminder to the end of the quiet window, which falls the next morning', () {
      // Due at 00:30, offset 60 min -> would fire at 23:30 the evening before,
      // inside the overnight quiet window that ends 07:00 the FOLLOWING morning.
      final dueAt = DateTime(2026, 12, 6, 0, 30);
      final now = DateTime(2026, 11, 1);
      final result = computeReminderTime(dueAt: dueAt, offsetMinutes: 60, now: now);
      expect(result, DateTime(2026, 12, 6, 7, 0));
    });

    test('pushes an early-morning reminder to the end of quiet hours', () {
      // Due at 08:00, offset 120 min -> would fire at 06:00, inside quiet hours.
      final dueAt = DateTime(2026, 12, 6, 8, 0);
      final now = DateTime(2026, 11, 1);
      final result = computeReminderTime(dueAt: dueAt, offsetMinutes: 120, now: now);
      expect(result, DateTime(2026, 12, 6, 7, 0));
    });

    test('never returns a time before "now" — fires immediately instead of in the past', () {
      final dueAt = DateTime(2026, 11, 1, 10, 0);
      final now = DateTime(2026, 11, 1, 9, 0);
      // Offset so large the computed reminder time is in the past relative to now.
      final result = computeReminderTime(dueAt: dueAt, offsetMinutes: 24 * 60, now: now);
      expect(result, now);
    });

    test('respects a custom quiet-hours window', () {
      final dueAt = DateTime(2026, 12, 5, 13, 30); // 1:30pm
      final now = DateTime(2026, 11, 1);
      final result = computeReminderTime(
        dueAt: dueAt,
        offsetMinutes: 30, // -> 13:00, inside a 12:00-14:00 custom quiet window
        now: now,
        quietHours: const QuietHours(startHour: 12, endHour: 14),
      );
      expect(result, DateTime(2026, 12, 5, 14, 0));
    });
  });
}
