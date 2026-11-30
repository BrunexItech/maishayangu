/// §10/§25 — mirrors backend/src/modules/productivity/schemas.ts exactly so
/// the create-goal form can pick the right input UI and the right
/// progress_method without an extra round trip.
enum GoalType { numeric, milestone, completion, habitLinked, custom }

enum GoalDirection { increase, decrease }

enum GoalPriority { low, medium, high }

enum GoalStatus { active, paused, completed, archived }

extension GoalTypeJson on GoalType {
  String get value => switch (this) {
        GoalType.numeric => 'numeric',
        GoalType.milestone => 'milestone',
        GoalType.completion => 'completion',
        GoalType.habitLinked => 'habitLinked',
        GoalType.custom => 'custom',
      };

  static GoalType fromValue(String value) => switch (value) {
        'numeric' => GoalType.numeric,
        'milestone' => GoalType.milestone,
        'completion' => GoalType.completion,
        'habitLinked' => GoalType.habitLinked,
        _ => GoalType.custom,
      };

  /// The progress_method a new goal of this type should default to.
  String get defaultProgressMethod => switch (this) {
        GoalType.numeric => 'numeric',
        GoalType.milestone => 'milestones',
        GoalType.completion => 'completion',
        GoalType.habitLinked => 'userReported',
        GoalType.custom => 'userReported',
      };
}

extension GoalDirectionJson on GoalDirection {
  String get value => this == GoalDirection.decrease ? 'decrease' : 'increase';
  static GoalDirection fromValue(String value) => value == 'decrease' ? GoalDirection.decrease : GoalDirection.increase;
}

extension GoalPriorityJson on GoalPriority {
  String get value => switch (this) {
        GoalPriority.low => 'low',
        GoalPriority.medium => 'medium',
        GoalPriority.high => 'high',
      };
  static GoalPriority fromValue(String? value) => switch (value) {
        'low' => GoalPriority.low,
        'high' => GoalPriority.high,
        _ => GoalPriority.medium,
      };
}

extension GoalStatusJson on GoalStatus {
  String get value => switch (this) {
        GoalStatus.active => 'active',
        GoalStatus.paused => 'paused',
        GoalStatus.completed => 'completed',
        GoalStatus.archived => 'archived',
      };
  static GoalStatus fromValue(String value) => switch (value) {
        'paused' => GoalStatus.paused,
        'completed' => GoalStatus.completed,
        'archived' => GoalStatus.archived,
        _ => GoalStatus.active,
      };
}
