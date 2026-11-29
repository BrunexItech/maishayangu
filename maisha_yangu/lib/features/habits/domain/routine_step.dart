/// A routine step is either a reference to an existing habit or a
/// free-standing custom step — mirrors
/// backend/src/modules/productivity/schemas.ts's `routineStepSchema`.
class RoutineStep {
  const RoutineStep.habit({required this.habitId, this.durationMinutes})
      : type = 'habit',
        title = null;
  const RoutineStep.custom({required String title, this.durationMinutes})
      : type = 'custom',
        title = title,
        habitId = null;

  final String type; // 'habit' | 'custom'
  final String? habitId;
  final String? title;
  final int? durationMinutes;

  Map<String, dynamic> toJson() => {
        'type': type,
        if (habitId != null) 'habitId': habitId,
        if (title != null) 'title': title,
        if (durationMinutes != null) 'durationMinutes': durationMinutes,
      };

  factory RoutineStep.fromJson(Map<String, dynamic> json) {
    if (json['type'] == 'habit') {
      return RoutineStep.habit(habitId: json['habitId'] as String, durationMinutes: json['durationMinutes'] as int?);
    }
    return RoutineStep.custom(title: json['title'] as String, durationMinutes: json['durationMinutes'] as int?);
  }
}
