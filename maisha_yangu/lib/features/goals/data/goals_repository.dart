import '../../../core/network/api_client.dart';
import '../domain/goal_enums.dart';

class Goal {
  Goal({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.reason,
    required this.goalType,
    required this.targetDate,
    required this.priority,
    required this.status,
    required this.progressMethod,
    required this.startingValue,
    required this.targetValue,
    required this.currentValue,
    required this.unit,
    required this.direction,
    required this.isPrivate,
    required this.createdAt,
    required this.updatedAt,
    required this.completedAt,
  });

  final String id;
  final String title;
  final String? category;
  final String? description;
  final String? reason;
  final GoalType goalType;
  final DateTime? targetDate;
  final GoalPriority priority;
  final GoalStatus status;
  final String progressMethod;
  final double? startingValue;
  final double? targetValue;
  final double? currentValue;
  final String? unit;
  final GoalDirection direction;
  final bool isPrivate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  factory Goal.fromJson(Map<String, dynamic> json) => Goal(
        id: json['id'] as String,
        title: json['title'] as String,
        category: json['category'] as String?,
        description: json['description'] as String?,
        reason: json['reason'] as String?,
        goalType: GoalTypeJson.fromValue(json['goal_type'] as String? ?? 'custom'),
        targetDate: json['target_date'] != null ? DateTime.parse(json['target_date'] as String) : null,
        priority: GoalPriorityJson.fromValue(json['priority'] as String?),
        status: GoalStatusJson.fromValue(json['status'] as String? ?? 'active'),
        progressMethod: json['progress_method'] as String,
        startingValue: json['starting_value'] != null ? double.parse(json['starting_value'].toString()) : null,
        targetValue: json['target_value'] != null ? double.parse(json['target_value'].toString()) : null,
        currentValue: json['current_value'] != null ? double.parse(json['current_value'].toString()) : null,
        unit: json['unit'] as String?,
        direction: GoalDirectionJson.fromValue(json['direction'] as String? ?? 'increase'),
        isPrivate: json['is_private'] as bool? ?? true,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at'] as String) : DateTime.parse(json['created_at'] as String),
        completedAt: json['completed_at'] != null ? DateTime.parse(json['completed_at'] as String) : null,
      );
}

class GoalMilestone {
  GoalMilestone({
    required this.id,
    required this.goalId,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.weight,
    required this.status,
    required this.notes,
    required this.position,
    required this.completed,
  });
  final String id;
  final String goalId;
  final String title;
  final String? description;
  final DateTime? dueDate;
  final double weight;
  final String status; // upcoming|in_progress|completed
  final String? notes;
  final int position;
  final bool completed;

  factory GoalMilestone.fromJson(Map<String, dynamic> json) => GoalMilestone(
        id: json['id'] as String,
        goalId: json['goal_id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        dueDate: json['due_date'] != null ? DateTime.parse(json['due_date'] as String) : null,
        weight: double.parse(json['weight'].toString()),
        status: json['status'] as String? ?? 'upcoming',
        notes: json['notes'] as String?,
        position: json['position'] as int? ?? 0,
        completed: json['completed_at'] != null,
      );
}

class GoalActionStep {
  GoalActionStep({
    required this.id,
    required this.goalId,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.priority,
    required this.status,
    required this.durationMinutes,
    required this.notes,
    required this.position,
  });
  final String id;
  final String goalId;
  final String title;
  final String? description;
  final DateTime? dueDate;
  final String priority; // low|normal|high
  final String status; // pending|completed
  final int? durationMinutes;
  final String? notes;
  final int position;

  bool get completed => status == 'completed';

  factory GoalActionStep.fromJson(Map<String, dynamic> json) => GoalActionStep(
        id: json['id'] as String,
        goalId: json['goal_id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        dueDate: json['due_date'] != null ? DateTime.parse(json['due_date'] as String) : null,
        priority: json['priority'] as String? ?? 'normal',
        status: json['status'] as String? ?? 'pending',
        durationMinutes: json['duration_minutes'] as int?,
        notes: json['notes'] as String?,
        position: json['position'] as int? ?? 0,
      );
}

class GoalProgressUpdate {
  GoalProgressUpdate({required this.id, required this.value, required this.changeAmount, required this.note, required this.occurredOn});
  final String id;
  final double value;
  final double? changeAmount;
  final String? note;
  final DateTime occurredOn;

  factory GoalProgressUpdate.fromJson(Map<String, dynamic> json) => GoalProgressUpdate(
        id: json['id'] as String,
        value: double.parse(json['value'].toString()),
        changeAmount: json['change_amount'] != null ? double.parse(json['change_amount'].toString()) : null,
        note: json['note'] as String?,
        occurredOn: DateTime.parse(json['occurred_on'] as String),
      );
}

class GoalProgress {
  GoalProgress({required this.fraction, required this.method});
  final double fraction;
  final String method;

  factory GoalProgress.fromJson(Map<String, dynamic> json) =>
      GoalProgress(fraction: (json['fraction'] as num).toDouble(), method: json['method'] as String);
}

class GoalReflection {
  GoalReflection({
    required this.id,
    required this.goalId,
    required this.milestoneId,
    required this.title,
    required this.body,
    required this.tags,
    required this.occurredOn,
  });
  final String id;
  final String? goalId;
  final String? milestoneId;
  final String? title;
  final String body;
  final List<String> tags;
  final DateTime occurredOn;

  factory GoalReflection.fromJson(Map<String, dynamic> json) => GoalReflection(
        id: json['id'] as String,
        goalId: json['goal_id'] as String?,
        milestoneId: json['milestone_id'] as String?,
        title: json['title'] as String?,
        body: json['body'] as String,
        tags: (json['tags'] as List<dynamic>? ?? []).cast<String>(),
        occurredOn: DateTime.parse(json['occurred_on'] as String),
      );
}

/// Talks to backend/src/modules/productivity/router.ts Goals & Personal
/// Growth endpoints. Progress is always fetched from the server, never
/// computed client-side, so the "method in use" label is always correct.
class GoalsRepository {
  GoalsRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<List<Goal>> listGoals({String? status}) async {
    final response = await _apiClient.dio.get<List<dynamic>>('/goals', queryParameters: status != null ? {'status': status} : null);
    return response.data!.map((e) => Goal.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Goal> getGoal(String goalId) async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/goals/$goalId');
    return Goal.fromJson(response.data!);
  }

  Future<Goal> createGoal({
    required String title,
    String? category,
    String? description,
    String? reason,
    required GoalType goalType,
    DateTime? targetDate,
    GoalPriority priority = GoalPriority.medium,
    required String progressMethod,
    double? startingValue,
    double? targetValue,
    double? currentValue,
    String? unit,
    GoalDirection direction = GoalDirection.increase,
    bool isPrivate = true,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/goals', data: {
      'title': title,
      if (category != null) 'category': category,
      if (description != null) 'description': description,
      if (reason != null) 'reason': reason,
      'goalType': goalType.value,
      if (targetDate != null) 'targetDate': targetDate.toIso8601String(),
      'priority': priority.value,
      'progressMethod': progressMethod,
      if (startingValue != null) 'startingValue': startingValue,
      if (targetValue != null) 'targetValue': targetValue,
      if (currentValue != null) 'currentValue': currentValue,
      if (unit != null) 'unit': unit,
      'direction': direction.value,
      'isPrivate': isPrivate,
    });
    return Goal.fromJson(response.data!);
  }

  Future<Goal> updateGoal(
    String goalId, {
    String? title,
    String? category,
    String? description,
    String? reason,
    DateTime? targetDate,
    bool clearTargetDate = false,
    GoalPriority? priority,
    GoalStatus? status,
    double? startingValue,
    double? targetValue,
    String? unit,
    GoalDirection? direction,
    bool? isPrivate,
  }) async {
    final response = await _apiClient.dio.patch<Map<String, dynamic>>('/goals/$goalId', data: {
      if (title != null) 'title': title,
      if (category != null) 'category': category,
      if (description != null) 'description': description,
      if (reason != null) 'reason': reason,
      if (targetDate != null) 'targetDate': targetDate.toIso8601String(),
      if (clearTargetDate) 'targetDate': null,
      if (priority != null) 'priority': priority.value,
      if (status != null) 'status': status.value,
      if (startingValue != null) 'startingValue': startingValue,
      if (targetValue != null) 'targetValue': targetValue,
      if (unit != null) 'unit': unit,
      if (direction != null) 'direction': direction.value,
      if (isPrivate != null) 'isPrivate': isPrivate,
    });
    return Goal.fromJson(response.data!);
  }

  Future<void> deleteGoal(String goalId) => _apiClient.dio.delete<dynamic>('/goals/$goalId');

  // --- Milestones ------------------------------------------------------------

  Future<List<GoalMilestone>> listMilestones(String goalId) async {
    final response = await _apiClient.dio.get<List<dynamic>>('/goals/$goalId/milestones');
    return response.data!.map((e) => GoalMilestone.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<GoalMilestone> addMilestone(
    String goalId,
    String title, {
    String? description,
    DateTime? dueDate,
    double weight = 1,
    String? notes,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/goals/$goalId/milestones', data: {
      'title': title,
      if (description != null) 'description': description,
      if (dueDate != null) 'dueDate': dueDate.toIso8601String(),
      'weight': weight,
      if (notes != null) 'notes': notes,
    });
    return GoalMilestone.fromJson(response.data!);
  }

  Future<GoalMilestone> updateMilestone(
    String goalId,
    String milestoneId, {
    String? title,
    String? description,
    DateTime? dueDate,
    double? weight,
    String? notes,
    String? status,
    int? position,
  }) async {
    final response = await _apiClient.dio.patch<Map<String, dynamic>>('/goals/$goalId/milestones/$milestoneId', data: {
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (dueDate != null) 'dueDate': dueDate.toIso8601String(),
      if (weight != null) 'weight': weight,
      if (notes != null) 'notes': notes,
      if (status != null) 'status': status,
      if (position != null) 'position': position,
    });
    return GoalMilestone.fromJson(response.data!);
  }

  Future<void> completeMilestone(String goalId, String milestoneId) {
    return _apiClient.dio.post<dynamic>('/goals/$goalId/milestones/$milestoneId/complete');
  }

  Future<void> deleteMilestone(String goalId, String milestoneId) {
    return _apiClient.dio.delete<dynamic>('/goals/$goalId/milestones/$milestoneId');
  }

  // --- Action steps ------------------------------------------------------------

  Future<List<GoalActionStep>> listActionSteps(String goalId) async {
    final response = await _apiClient.dio.get<List<dynamic>>('/goals/$goalId/action-steps');
    return response.data!.map((e) => GoalActionStep.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<GoalActionStep> addActionStep(
    String goalId,
    String title, {
    String? description,
    DateTime? dueDate,
    String priority = 'normal',
    int? durationMinutes,
    String? notes,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/goals/$goalId/action-steps', data: {
      'title': title,
      if (description != null) 'description': description,
      if (dueDate != null) 'dueDate': dueDate.toIso8601String(),
      'priority': priority,
      if (durationMinutes != null) 'durationMinutes': durationMinutes,
      if (notes != null) 'notes': notes,
    });
    return GoalActionStep.fromJson(response.data!);
  }

  Future<GoalActionStep> updateActionStep(
    String goalId,
    String stepId, {
    String? title,
    String? description,
    DateTime? dueDate,
    String? priority,
    String? status,
    int? durationMinutes,
    String? notes,
    int? position,
  }) async {
    final response = await _apiClient.dio.patch<Map<String, dynamic>>('/goals/$goalId/action-steps/$stepId', data: {
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (dueDate != null) 'dueDate': dueDate.toIso8601String(),
      if (priority != null) 'priority': priority,
      if (status != null) 'status': status,
      if (durationMinutes != null) 'durationMinutes': durationMinutes,
      if (notes != null) 'notes': notes,
      if (position != null) 'position': position,
    });
    return GoalActionStep.fromJson(response.data!);
  }

  Future<void> deleteActionStep(String goalId, String stepId) {
    return _apiClient.dio.delete<dynamic>('/goals/$goalId/action-steps/$stepId');
  }

  // --- Progress ------------------------------------------------------------

  Future<GoalProgress> getProgress(String goalId) async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/goals/$goalId/progress');
    return GoalProgress.fromJson(response.data!);
  }

  Future<void> setUserReportedProgress(String goalId, double fraction) {
    return _apiClient.dio.put<dynamic>('/goals/$goalId/progress', data: {'fraction': fraction});
  }

  /// §14: [mode] must be explicit — 'setValue' replaces the current value,
  /// 'increment' adds [amount] to it. The server never guesses.
  Future<Goal> recordProgress(String goalId, {required String mode, required double amount, String? note, DateTime? occurredOn}) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/goals/$goalId/progress-updates', data: {
      'mode': mode,
      'amount': amount,
      if (note != null) 'note': note,
      if (occurredOn != null) 'occurredOn': occurredOn.toIso8601String(),
    });
    return Goal.fromJson(response.data!);
  }

  Future<List<GoalProgressUpdate>> listProgressUpdates(String goalId) async {
    final response = await _apiClient.dio.get<List<dynamic>>('/goals/$goalId/progress-updates');
    return response.data!.map((e) => GoalProgressUpdate.fromJson(e as Map<String, dynamic>)).toList();
  }

  // --- Links (habits/savings goals/tasks) -------------------------------------

  Future<void> linkToGoal(String goalId, {required String linkedTable, required String linkedId}) {
    return _apiClient.dio.post<dynamic>('/goals/$goalId/links', data: {'linkedTable': linkedTable, 'linkedId': linkedId});
  }

  Future<List<Map<String, dynamic>>> listGoalLinks(String goalId) async {
    final response = await _apiClient.dio.get<List<dynamic>>('/goals/$goalId/links');
    return response.data!.cast<Map<String, dynamic>>();
  }

  Future<void> deleteGoalLink(String goalId, String linkId) {
    return _apiClient.dio.delete<dynamic>('/goals/$goalId/links/$linkId');
  }

  // --- Personal Growth Journal (reflections) ----------------------------------

  Future<List<GoalReflection>> listReflections({String? goalId}) async {
    final response = await _apiClient.dio.get<List<dynamic>>('/goal-reflections', queryParameters: goalId != null ? {'goalId': goalId} : null);
    return response.data!.map((e) => GoalReflection.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<GoalReflection> addReflection({
    String? goalId,
    String? milestoneId,
    String? title,
    required String body,
    List<String> tags = const [],
    DateTime? occurredOn,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/goal-reflections', data: {
      if (goalId != null) 'goalId': goalId,
      if (milestoneId != null) 'milestoneId': milestoneId,
      if (title != null) 'title': title,
      'body': body,
      'tags': tags,
      if (occurredOn != null) 'occurredOn': occurredOn.toIso8601String(),
    });
    return GoalReflection.fromJson(response.data!);
  }

  Future<GoalReflection> updateReflection(String reflectionId, {String? title, String? body, List<String>? tags}) async {
    final response = await _apiClient.dio.patch<Map<String, dynamic>>('/goal-reflections/$reflectionId', data: {
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (tags != null) 'tags': tags,
    });
    return GoalReflection.fromJson(response.data!);
  }

  Future<void> deleteReflection(String reflectionId) {
    return _apiClient.dio.delete<dynamic>('/goal-reflections/$reflectionId');
  }
}
