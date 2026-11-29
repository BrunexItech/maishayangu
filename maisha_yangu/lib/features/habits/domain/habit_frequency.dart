/// Dart mirror of backend/src/modules/productivity/schemas.ts's
/// `frequencySchema` and domain.ts's `expandScheduledDates` — kept
/// behaviourally identical so the Calendar/Insights screens can classify a
/// day as scheduled-vs-not without an extra round trip per date, and so the
/// create/edit form sends exactly what the backend expects. §16 "do not
/// treat unscheduled days as missed days" depends on this being correct.
library;

enum HabitFrequencyType { daily, timesPerWeek, specificDays, everyNDays }

class HabitFrequency {
  const HabitFrequency.daily() : type = HabitFrequencyType.daily, count = null, days = const [], n = null;
  const HabitFrequency.timesPerWeek(int count) : type = HabitFrequencyType.timesPerWeek, count = count, days = const [], n = null;
  const HabitFrequency.specificDays(List<int> days) : type = HabitFrequencyType.specificDays, days = days, count = null, n = null;
  const HabitFrequency.everyNDays(int n) : type = HabitFrequencyType.everyNDays, n = n, count = null, days = const [];

  final HabitFrequencyType type;
  final int? count; // timesPerWeek
  final List<int> days; // specificDays, 0=Sunday..6=Saturday (matches backend)
  final int? n; // everyNDays

  Map<String, dynamic> toJson() => switch (type) {
        HabitFrequencyType.daily => {'type': 'daily'},
        HabitFrequencyType.timesPerWeek => {'type': 'timesPerWeek', 'count': count},
        HabitFrequencyType.specificDays => {'type': 'specificDays', 'days': days},
        HabitFrequencyType.everyNDays => {'type': 'everyNDays', 'n': n},
      };

  factory HabitFrequency.fromJson(Map<String, dynamic> json) {
    switch (json['type'] as String) {
      case 'timesPerWeek':
        return HabitFrequency.timesPerWeek(json['count'] as int);
      case 'specificDays':
        return HabitFrequency.specificDays((json['days'] as List<dynamic>).cast<int>());
      case 'everyNDays':
        return HabitFrequency.everyNDays(json['n'] as int);
      default:
        return const HabitFrequency.daily();
    }
  }

  /// Whether [date] is a day this habit is actually scheduled — the
  /// everyNDays case is anchored to [anchor] (the habit's `createdAt`),
  /// mirroring the backend's own anchor (also createdAt) exactly.
  bool isScheduledOn(DateTime date, {required DateTime anchor}) {
    final d = DateTime(date.year, date.month, date.day);
    switch (type) {
      case HabitFrequencyType.daily:
        return true;
      case HabitFrequencyType.timesPerWeek:
        return true; // no fixed days — any day counts toward the weekly count
      case HabitFrequencyType.specificDays:
        // Dart's DateTime.weekday is 1=Mon..7=Sun; backend days are 0=Sun..6=Sat.
        final backendDay = d.weekday % 7;
        return days.contains(backendDay);
      case HabitFrequencyType.everyNDays:
        final a = DateTime(anchor.year, anchor.month, anchor.day);
        final diff = d.difference(a).inDays;
        return diff >= 0 && diff % (n ?? 1) == 0;
    }
  }

  String label() => switch (type) {
        HabitFrequencyType.daily => 'Every day',
        HabitFrequencyType.timesPerWeek => '$count× per week',
        HabitFrequencyType.specificDays => 'Specific days',
        HabitFrequencyType.everyNDays => 'Every $n days',
      };
}
