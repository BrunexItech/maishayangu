/// §12.4: "quiet hours (default 21:00–07:00, with a per-medication override)."
/// A reminder that would otherwise fire inside quiet hours is pushed to the
/// end of the quiet window instead of silently dropped or firing anyway —
/// the user still gets it, just not while they're (presumably) asleep.
class QuietHours {
  const QuietHours({this.startHour = 21, this.endHour = 7});

  final int startHour; // inclusive
  final int endHour; // exclusive

  bool contains(DateTime time) {
    final hour = time.hour;
    if (startHour > endHour) {
      // Wraps midnight, e.g. 21:00-07:00.
      return hour >= startHour || hour < endHour;
    }
    return hour >= startHour && hour < endHour;
  }
}

/// Computes when a reminder should actually fire: [dueAt] minus
/// [offsetMinutes], then pushed past the end of quiet hours if that lands
/// inside them. Never fires in the past relative to [now] — a reminder
/// whose computed time has already passed fires immediately instead
/// (callers decide what "immediately" means; this just never returns a
/// stale timestamp silently).
DateTime computeReminderTime({
  required DateTime dueAt,
  required int offsetMinutes,
  required DateTime now,
  QuietHours quietHours = const QuietHours(),
}) {
  var reminderTime = dueAt.subtract(Duration(minutes: offsetMinutes));

  if (quietHours.contains(reminderTime)) {
    final endOfQuietHoursToday =
        DateTime(reminderTime.year, reminderTime.month, reminderTime.day, quietHours.endHour);

    // A wrapping window (e.g. 21:00-07:00) spans two calendar days. Being in
    // its evening part (hour >= startHour) means the window's end is
    // tomorrow morning; being in its early-morning part means it ends this
    // morning. A non-wrapping window (e.g. 12:00-14:00) always ends the
    // same day it started — there is no "evening part" to disambiguate.
    final isWrapping = quietHours.startHour > quietHours.endHour;
    final endsTomorrow = isWrapping && reminderTime.hour >= quietHours.startHour;
    reminderTime = endsTomorrow ? endOfQuietHoursToday.add(const Duration(days: 1)) : endOfQuietHoursToday;
  }

  if (reminderTime.isBefore(now)) {
    return now;
  }
  return reminderTime;
}
