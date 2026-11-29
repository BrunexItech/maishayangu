import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/cycle/data/cycle_providers.dart';
import 'notification_providers.dart';
import 'reminder_timing.dart';

/// §18 — cycle-specific reminder scheduling, built on the app's one shared
/// [NotificationScheduler] (never a second notification plugin instance).
/// Permission/configurability/disableability all come from that shared
/// scheduler and Cycle Settings' own toggles; this class only decides *when*
/// each cycle reminder should fire.
class CycleNotificationScheduler {
  const CycleNotificationScheduler(this._ref);
  final Ref _ref;

  static const _periodReminderId = 'period_estimate';
  static const _fertileWindowReminderId = 'fertile_window';
  static const _dailyCheckInReminderId = 'daily_checkin';

  /// Re-reads Cycle Settings' saved preferences and the current prediction,
  /// then schedules or cancels each reminder type accordingly — called
  /// right after preferences are saved (§18: "recalculated when relevant
  /// cycle data changes") so a reminder never fires for a now-stale
  /// prediction.
  Future<void> rescheduleFromPreferences(WidgetRef ref) async {
    final scheduler = ref.read(notificationSchedulerProvider);
    final granted = await scheduler.requestPermission();
    if (!granted) return;

    final prefs = await ref.read(cycleRepositoryProvider).getPreferences();
    final reminderPrefs = jsonDecode(prefs.reminderPreferencesJson) as Map<String, dynamic>;
    final periodReminder = reminderPrefs['periodReminder'] as bool? ?? false;
    final fertileWindowReminder = reminderPrefs['fertileWindowReminder'] as bool? ?? false;
    final dailyCheckInReminder = reminderPrefs['dailyCheckInReminder'] as bool? ?? false;

    if (periodReminder || fertileWindowReminder) {
      final prediction = await ref.read(cycleRepositoryProvider).getPrediction();
      if (periodReminder && prediction.hasEnoughData) {
        final fireAt = computeReminderTime(dueAt: prediction.nextPeriodEstimate!, offsetMinutes: 2 * 24 * 60, now: DateTime.now());
        await scheduler.scheduleCycleReminder(id: _periodReminderId, fireAt: fireAt);
      } else {
        await scheduler.cancelCycleReminder(_periodReminderId);
      }

      if (fertileWindowReminder && prediction.hasEnoughData && prediction.fertileWindowEnabled && prediction.fertileWindowStart != null) {
        await scheduler.scheduleCycleReminder(id: _fertileWindowReminderId, fireAt: prediction.fertileWindowStart!);
      } else {
        await scheduler.cancelCycleReminder(_fertileWindowReminderId);
      }
    } else {
      await scheduler.cancelCycleReminder(_periodReminderId);
      await scheduler.cancelCycleReminder(_fertileWindowReminderId);
    }

    if (dailyCheckInReminder) {
      await scheduler.scheduleDailyCycleReminder(id: _dailyCheckInReminderId, hour: 20, minute: 0);
    } else {
      await scheduler.cancelDailyCycleReminder(_dailyCheckInReminderId);
    }
  }

  Future<void> cancelAll() async {
    final scheduler = _ref.read(notificationSchedulerProvider);
    await scheduler.cancelCycleReminder(_periodReminderId);
    await scheduler.cancelCycleReminder(_fertileWindowReminderId);
    await scheduler.cancelDailyCycleReminder(_dailyCheckInReminderId);
  }
}

final cycleNotificationSchedulerProvider = Provider<CycleNotificationScheduler>((ref) => CycleNotificationScheduler(ref));
