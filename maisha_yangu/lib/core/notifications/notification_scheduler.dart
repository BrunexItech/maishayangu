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

  /// §18 cycle reminders. Wording is deliberately generic/discreet — never
  /// "period" or "fertile window" in a notification body, since these can
  /// show on a lock screen before the device is unlocked (§18: "avoid
  /// exposing sensitive reproductive information on lock screens by
  /// default").
  static const _discreetTitle = 'Maisha Yangu';
  static const _discreetBody = 'Your wellness reminder is ready.';

  Future<void> scheduleCycleReminder({required String id, required DateTime fireAt}) async {
    await init();
    if (fireAt.isBefore(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: stableNotificationId('cycle', id),
      title: _discreetTitle,
      body: _discreetBody,
      scheduledDate: tz.TZDateTime.from(fireAt, tz.local),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('cycle', 'Wellness reminders', importance: Importance.defaultImportance),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  /// A recurring daily reminder (e.g. the check-in prompt) fired at the same
  /// time every day via [DateTimeComponents.time] — flutter_local_notifications'
  /// own repeat mechanism, not a manually re-scheduled one-shot.
  Future<void> scheduleDailyCycleReminder({required String id, required int hour, required int minute}) async {
    await init();
    final now = tz.TZDateTime.now(tz.local);
    var first = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (first.isBefore(now)) first = first.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: stableNotificationId('cycle_daily', id),
      title: _discreetTitle,
      body: _discreetBody,
      scheduledDate: first,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('cycle', 'Wellness reminders', importance: Importance.defaultImportance),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelCycleReminder(String id) => _plugin.cancel(id: stableNotificationId('cycle', id));

  Future<void> cancelDailyCycleReminder(String id) => _plugin.cancel(id: stableNotificationId('cycle_daily', id));

  /// Preventive Health module reminders — BP recording, screening,
  /// action-plan and follow-up — reuse the same discreet wording and daily
  /// repeat mechanism as the cycle reminders above rather than a second
  /// notification system.
  Future<void> scheduleHealthDailyReminder({required String id, required int hour, required int minute}) async {
    await init();
    final now = tz.TZDateTime.now(tz.local);
    var first = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (first.isBefore(now)) first = first.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: stableNotificationId('health_daily', id),
      title: _discreetTitle,
      body: _discreetBody,
      scheduledDate: first,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('health', 'Wellness reminders', importance: Importance.defaultImportance),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelHealthDailyReminder(String id) => _plugin.cancel(id: stableNotificationId('health_daily', id));

  /// Fitness workout reminders (§13) — same discreet daily-repeat pattern.
  Future<void> scheduleFitnessDailyReminder({required String id, required int hour, required int minute}) async {
    await init();
    final now = tz.TZDateTime.now(tz.local);
    var first = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (first.isBefore(now)) first = first.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: stableNotificationId('fitness_daily', id),
      title: _discreetTitle,
      body: _discreetBody,
      scheduledDate: first,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('fitness', 'Wellness reminders', importance: Importance.defaultImportance),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelFitnessDailyReminder(String id) => _plugin.cancel(id: stableNotificationId('fitness_daily', id));

  /// Shopping budget alerts (§21) — one-shot, not a daily repeat, since
  /// they fire in response to a budget threshold being reached rather than
  /// on a schedule.
  /// Habits & routines reminders (§15) — same discreet daily-repeat
  /// pattern as every other module's reminders.
  Future<void> scheduleHabitDailyReminder({required String id, required int hour, required int minute}) async {
    await init();
    final now = tz.TZDateTime.now(tz.local);
    var first = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (first.isBefore(now)) first = first.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: stableNotificationId('habit_daily', id),
      title: _discreetTitle,
      body: _discreetBody,
      scheduledDate: first,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('habits', 'Wellness reminders', importance: Importance.defaultImportance),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelHabitDailyReminder(String id) => _plugin.cancel(id: stableNotificationId('habit_daily', id));

  /// §22 Goal/milestone/action-step/review reminders — same supportive,
  /// discreet daily-repeat pattern as habit reminders, never exposing the
  /// goal's title in the notification preview.
  Future<void> scheduleGoalDailyReminder({required String id, required int hour, required int minute}) async {
    await init();
    final now = tz.TZDateTime.now(tz.local);
    var first = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (first.isBefore(now)) first = first.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: stableNotificationId('goal_daily', id),
      title: _discreetTitle,
      body: _discreetBody,
      scheduledDate: first,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('goals', 'Goal reminders', importance: Importance.defaultImportance),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelGoalDailyReminder(String id) => _plugin.cancel(id: stableNotificationId('goal_daily', id));

  /// §15 Planner reminders (tasks/events/time blocks/daily planning/weekly
  /// review) — same supportive, discreet one-shot pattern. Scheduled at a
  /// specific moment (not a daily repeat), since a task/event reminder is
  /// tied to one due date/time, not an everyday routine.
  Future<void> schedulePlannerReminder({required String id, required DateTime at, String? body}) async {
    await init();
    final tzTime = tz.TZDateTime.from(at, tz.local);
    if (tzTime.isBefore(tz.TZDateTime.now(tz.local))) return;
    await _plugin.zonedSchedule(
      id: stableNotificationId('planner', id),
      title: _discreetTitle,
      body: body ?? _discreetBody,
      scheduledDate: tzTime,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('planner', 'Planner reminders', importance: Importance.defaultImportance),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  Future<void> cancelPlannerReminder(String id) => _plugin.cancel(id: stableNotificationId('planner', id));

  Future<void> showShoppingBudgetAlert({required String id, required String title, required String body}) async {
    await init();
    await _plugin.show(
      id: stableNotificationId('shopping_alert', id),
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails('shopping', 'Shopping budget alerts', importance: Importance.high),
        iOS: DarwinNotificationDetails(),
      ),
    );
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
