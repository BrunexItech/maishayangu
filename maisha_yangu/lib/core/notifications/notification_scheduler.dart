import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'reminder_timing.dart';

/// §12.4 notifications. One local-notification plugin instance for the
/// whole app; each reminder type (bills so far — §5.9) gets a stable
/// deterministic integer id derived from its own UUID so scheduling the
/// same bill twice replaces the old reminder instead of duplicating it
/// (spec acceptance criterion: "recurring reminders are not duplicated").
class NotificationScheduler {
  NotificationScheduler() : _plugin = FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    await _plugin.initialize(
      settings: const InitializationSettings(android: androidSettings, iOS: iosSettings),
    );
    _initialized = true;
  }

  /// §12.4: "request POST_NOTIFICATIONS at runtime (Android 13+)" and
  /// "handle the exact-alarm permission". Returns whether both were
  /// granted — callers show their own plain-language explanation before
  /// calling this (§4.1: just-in-time permissions), not a bare OS dialog
  /// with no context. A reminder can still be scheduled without the exact-
  /// alarm grant (Android degrades it to an inexact alarm instead of
  /// refusing it outright), so only the notifications permission is
  /// treated as blocking.
  Future<bool> requestPermission() async {
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final notificationsGranted = await androidImpl?.requestNotificationsPermission();
    await androidImpl?.requestExactAlarmsPermission();
    return notificationsGranted ?? true; // non-Android platforms: assume granted, iOS asks via DarwinInitializationSettings
  }

  Future<void> scheduleBillReminder({
    required String billId,
    required String title,
    required String body,
    required DateTime dueAt,
    required int offsetMinutes,
  }) async {
    await init();
    final reminderTime = computeReminderTime(
      dueAt: dueAt,
      offsetMinutes: offsetMinutes,
      now: DateTime.now(),
    );

    await _plugin.zonedSchedule(
      id: stableNotificationId('bill', billId),
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(reminderTime, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('bills', 'Bills and reminders', importance: Importance.high),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> cancelBillReminder(String billId) {
    return _plugin.cancel(id: stableNotificationId('bill', billId));
  }
}

/// flutter_local_notifications ids are 32-bit ints; UUIDs aren't, so this
/// derives a stable one from the entity's own id — same entity always maps
/// to the same notification id, so re-scheduling replaces rather than
/// duplicates (spec: "recurring reminders are not duplicated"). Uses an
/// explicit FNV-1a hash rather than Dart's `String.hashCode`, which is only
/// documented to be consistent within a single program run, not guaranteed
/// stable across app restarts — exactly the case that matters here, since
/// reminders need to resolve to the same id days or weeks apart.
int stableNotificationId(String prefix, String entityId) {
  const fnvPrime = 16777619;
  var hash = 2166136261;
  for (final codeUnit in '$prefix:$entityId'.codeUnits) {
    hash = ((hash ^ codeUnit) * fnvPrime) & 0xFFFFFFFF;
  }
  return hash & 0x7FFFFFFF;
}
