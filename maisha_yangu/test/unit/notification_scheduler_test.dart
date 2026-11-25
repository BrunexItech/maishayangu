import 'package:flutter_test/flutter_test.dart';
import 'package:maisha_yangu/core/notifications/notification_scheduler.dart';

void main() {
  group('stableNotificationId (reminders must not duplicate across scheduling calls)', () {
    test('is deterministic for the same input', () {
      final a = stableNotificationId('bill', 'bill-123');
      final b = stableNotificationId('bill', 'bill-123');
      expect(a, b);
    });

    test('differs for different entity ids', () {
      final a = stableNotificationId('bill', 'bill-123');
      final b = stableNotificationId('bill', 'bill-456');
      expect(a, isNot(b));
    });

    test('differs for different prefixes with the same id, avoiding cross-module collisions', () {
      final a = stableNotificationId('bill', 'abc');
      final b = stableNotificationId('task', 'abc');
      expect(a, isNot(b));
    });

    test('always produces a non-negative 32-bit-safe int', () {
      for (final id in ['x', 'bill-1', 'a-very-long-uuid-like-string-1234567890']) {
        final result = stableNotificationId('bill', id);
        expect(result, greaterThanOrEqualTo(0));
        expect(result, lessThanOrEqualTo(0x7FFFFFFF));
      }
    });
  });
}
