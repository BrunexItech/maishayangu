/// Mirrors backend/src/modules/productivity/schemas.ts exactly.
enum TaskPriority { low, normal, high, urgent }

enum TaskStatus { pending, inProgress, completed, deferred, cancelled }

extension TaskPriorityJson on TaskPriority {
  String get value => switch (this) {
        TaskPriority.low => 'low',
        TaskPriority.normal => 'normal',
        TaskPriority.high => 'high',
        TaskPriority.urgent => 'urgent',
      };
  static TaskPriority fromValue(String? value) => switch (value) {
        'low' => TaskPriority.low,
        'high' => TaskPriority.high,
        'urgent' => TaskPriority.urgent,
        _ => TaskPriority.normal,
      };
}

extension TaskStatusJson on TaskStatus {
  String get value => switch (this) {
        TaskStatus.pending => 'pending',
        TaskStatus.inProgress => 'in_progress',
        TaskStatus.completed => 'completed',
        TaskStatus.deferred => 'deferred',
        TaskStatus.cancelled => 'cancelled',
      };
  static TaskStatus fromValue(String value) => switch (value) {
        'in_progress' => TaskStatus.inProgress,
        'completed' => TaskStatus.completed,
        'deferred' => TaskStatus.deferred,
        'cancelled' => TaskStatus.cancelled,
        _ => TaskStatus.pending,
      };
}

/// §9/§12 — mirrors backend's PlannerRecurrence (domain.ts) exactly. Monthly
/// recurrence is why this is a separate type from the Habits frequency.
sealed class PlannerRecurrence {
  const PlannerRecurrence();

  Map<String, dynamic> toJson();

  factory PlannerRecurrence.fromJson(Map<String, dynamic> json) {
    return switch (json['type'] as String) {
      'daily' => const PlannerRecurrenceDaily(),
      'weekly' => PlannerRecurrenceWeekly((json['days'] as List<dynamic>).cast<int>()),
      'monthly' => PlannerRecurrenceMonthly(json['dayOfMonth'] as int),
      'everyNDays' => PlannerRecurrenceEveryNDays(json['n'] as int),
      _ => const PlannerRecurrenceDaily(),
    };
  }

  String label() => switch (this) {
        PlannerRecurrenceDaily() => 'Daily',
        PlannerRecurrenceWeekly() => 'Weekly',
        PlannerRecurrenceMonthly() => 'Monthly',
        PlannerRecurrenceEveryNDays(:final n) => 'Every $n days',
      };
}

class PlannerRecurrenceDaily extends PlannerRecurrence {
  const PlannerRecurrenceDaily();
  @override
  Map<String, dynamic> toJson() => {'type': 'daily'};
}

class PlannerRecurrenceWeekly extends PlannerRecurrence {
  const PlannerRecurrenceWeekly(this.days);
  final List<int> days; // 0=Sunday..6=Saturday
  @override
  Map<String, dynamic> toJson() => {'type': 'weekly', 'days': days};
}

class PlannerRecurrenceMonthly extends PlannerRecurrence {
  const PlannerRecurrenceMonthly(this.dayOfMonth);
  final int dayOfMonth;
  @override
  Map<String, dynamic> toJson() => {'type': 'monthly', 'dayOfMonth': dayOfMonth};
}

class PlannerRecurrenceEveryNDays extends PlannerRecurrence {
  const PlannerRecurrenceEveryNDays(this.n);
  final int n;
  @override
  Map<String, dynamic> toJson() => {'type': 'everyNDays', 'n': n};
}

const plannerTaskCategories = [
  'Personal', 'Work', 'Family', 'Health', 'Fitness', 'Finance', 'Shopping', 'Education', 'Goals', 'Home', 'Other',
];
