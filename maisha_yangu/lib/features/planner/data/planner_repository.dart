import '../../../core/network/api_client.dart';
import '../domain/planner_enums.dart';

class PlannerTask {
  PlannerTask({
    required this.id,
    required this.title,
    required this.description,
    required this.priority,
    required this.status,
    required this.category,
    required this.dueAt,
    required this.startAt,
    required this.estimatedDurationMinutes,
    required this.actualDurationMinutes,
    required this.notes,
    required this.priorityDate,
    required this.archived,
    required this.habitId,
    required this.goalId,
    required this.recurrenceFrequency,
    required this.recurrenceEndDate,
    required this.recurrenceParentId,
    required this.isRecurringInstance,
    required this.createdAt,
    required this.completedAt,
  });

  final String id;
  final String title;
  final String? description;
  final TaskPriority priority;
  final TaskStatus status;
  final String? category;
  final DateTime? dueAt;
  final DateTime? startAt;
  final int? estimatedDurationMinutes;
  final int? actualDurationMinutes;
  final String? notes;
  final DateTime? priorityDate;
  final bool archived;
  final String? habitId;
  final String? goalId;
  final PlannerRecurrence? recurrenceFrequency;
  final DateTime? recurrenceEndDate;
  final String? recurrenceParentId;
  final bool isRecurringInstance;
  final DateTime createdAt;
  final DateTime? completedAt;

  bool get isOverdue => dueAt != null && dueAt!.isBefore(DateTime.now()) && status != TaskStatus.completed && status != TaskStatus.cancelled;

  factory PlannerTask.fromJson(Map<String, dynamic> json) => PlannerTask(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        priority: TaskPriorityJson.fromValue(json['priority'] as String?),
        status: TaskStatusJson.fromValue(json['status'] as String? ?? 'pending'),
        category: json['category'] as String?,
        dueAt: json['due_at'] != null ? DateTime.parse(json['due_at'] as String) : null,
        startAt: json['start_at'] != null ? DateTime.parse(json['start_at'] as String) : null,
        estimatedDurationMinutes: json['estimated_duration_minutes'] as int?,
        actualDurationMinutes: json['actual_duration_minutes'] as int?,
        notes: json['notes'] as String?,
        priorityDate: json['priority_date'] != null ? DateTime.parse(json['priority_date'] as String) : null,
        archived: json['archived'] as bool? ?? false,
        habitId: json['habit_id'] as String?,
        goalId: json['goal_id'] as String?,
        recurrenceFrequency: json['recurrence_frequency'] != null ? PlannerRecurrence.fromJson(json['recurrence_frequency'] as Map<String, dynamic>) : null,
        recurrenceEndDate: json['recurrence_end_date'] != null ? DateTime.parse(json['recurrence_end_date'] as String) : null,
        recurrenceParentId: json['recurrence_parent_id'] as String?,
        isRecurringInstance: json['is_recurring_instance'] as bool? ?? false,
        createdAt: DateTime.parse(json['created_at'] as String),
        completedAt: json['completed_at'] != null ? DateTime.parse(json['completed_at'] as String) : null,
      );
}

class ChecklistItem {
  ChecklistItem({required this.id, required this.taskId, required this.title, required this.completed, required this.position});
  final String id;
  final String taskId;
  final String title;
  final bool completed;
  final int position;

  factory ChecklistItem.fromJson(Map<String, dynamic> json) => ChecklistItem(
        id: json['id'] as String,
        taskId: json['task_id'] as String,
        title: json['title'] as String,
        completed: json['completed'] as bool? ?? false,
        position: json['position'] as int? ?? 0,
      );
}

class PlannerEvent {
  PlannerEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.startsAt,
    required this.endsAt,
    required this.allDay,
    required this.location,
    required this.category,
    required this.notes,
    required this.recurrenceParentId,
  });
  final String id;
  final String title;
  final String? description;
  final DateTime startsAt;
  final DateTime? endsAt;
  final bool allDay;
  final String? location;
  final String? category;
  final String? notes;
  final String? recurrenceParentId;

  factory PlannerEvent.fromJson(Map<String, dynamic> json) => PlannerEvent(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        startsAt: DateTime.parse(json['starts_at'] as String),
        endsAt: json['ends_at'] != null ? DateTime.parse(json['ends_at'] as String) : null,
        allDay: json['all_day'] as bool? ?? false,
        location: json['location'] as String?,
        category: json['category'] as String?,
        notes: json['notes'] as String?,
        recurrenceParentId: json['recurrence_parent_id'] as String?,
      );
}

class TimeBlock {
  TimeBlock({
    required this.id,
    required this.title,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.category,
    required this.notes,
    required this.linkedTaskId,
  });
  final String id;
  final String title;
  final DateTime date;
  final String startTime;
  final String endTime;
  final String? category;
  final String? notes;
  final String? linkedTaskId;

  factory TimeBlock.fromJson(Map<String, dynamic> json) => TimeBlock(
        id: json['id'] as String,
        title: json['title'] as String,
        date: DateTime.parse(json['date'] as String),
        startTime: json['start_time'] as String,
        endTime: json['end_time'] as String,
        category: json['category'] as String?,
        notes: json['notes'] as String?,
        linkedTaskId: json['linked_task_id'] as String?,
      );
}

class DailyPlan {
  DailyPlan({required this.date, required this.notes});
  final DateTime date;
  final String? notes;

  factory DailyPlan.fromJson(Map<String, dynamic> json) =>
      DailyPlan(date: DateTime.parse(json['date'] as String), notes: json['notes'] as String?);
}

class WeeklyReview {
  WeeklyReview({required this.weekStart, required this.reflection});
  final DateTime weekStart;
  final Map<String, String> reflection;

  factory WeeklyReview.fromJson(Map<String, dynamic> json) => WeeklyReview(
        weekStart: DateTime.parse(json['week_start'] as String),
        reflection: (json['reflection'] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(k, v as String)),
      );
}

/// Talks to backend/src/modules/productivity/router.ts Planner & Productivity
/// endpoints (tasks, checklists, events, time blocks, daily plans, weekly
/// reviews). Recurring tasks/events are materialized server-side at creation
/// time, never fabricated client-side.
class PlannerRepository {
  PlannerRepository(this._apiClient);
  final ApiClient _apiClient;

  // --- Tasks ---

  Future<List<PlannerTask>> listTasks({
    String? status,
    String? category,
    DateTime? priorityDate,
    bool overdue = false,
    bool unscheduled = false,
    String? search,
    DateTime? from,
    DateTime? to,
    bool includeArchived = false,
  }) async {
    final response = await _apiClient.dio.get<List<dynamic>>('/tasks', queryParameters: {
      if (status != null) 'status': status,
      if (category != null) 'category': category,
      if (priorityDate != null) 'priorityDate': priorityDate.toIso8601String().split('T').first,
      if (overdue) 'overdue': 'true',
      if (unscheduled) 'unscheduled': 'true',
      if (search != null && search.isNotEmpty) 'search': search,
      if (from != null) 'from': from.toIso8601String(),
      if (to != null) 'to': to.toIso8601String(),
      if (includeArchived) 'includeArchived': 'true',
    });
    return response.data!.map((e) => PlannerTask.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<PlannerTask> getTask(String taskId) async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/tasks/$taskId');
    return PlannerTask.fromJson(response.data!);
  }

  Future<PlannerTask> createTask({
    required String title,
    String? description,
    TaskPriority priority = TaskPriority.normal,
    String? category,
    DateTime? dueAt,
    DateTime? startAt,
    int? estimatedDurationMinutes,
    String? notes,
    String? habitId,
    String? goalId,
    PlannerRecurrence? recurrence,
    DateTime? recurrenceEndDate,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/tasks', data: {
      'title': title,
      if (description != null) 'description': description,
      'priority': priority.value,
      if (category != null) 'category': category,
      if (dueAt != null) 'dueAt': dueAt.toIso8601String(),
      if (startAt != null) 'startAt': startAt.toIso8601String(),
      if (estimatedDurationMinutes != null) 'estimatedDurationMinutes': estimatedDurationMinutes,
      if (notes != null) 'notes': notes,
      if (habitId != null) 'habitId': habitId,
      if (goalId != null) 'goalId': goalId,
      if (recurrence != null) 'recurrence': recurrence.toJson(),
      if (recurrenceEndDate != null) 'recurrenceEndDate': recurrenceEndDate.toIso8601String(),
    });
    return PlannerTask.fromJson(response.data!);
  }

  Future<PlannerTask> updateTask(
    String taskId, {
    String? title,
    String? description,
    TaskPriority? priority,
    String? category,
    TaskStatus? status,
    DateTime? dueAt,
    bool clearDueAt = false,
    int? estimatedDurationMinutes,
    int? actualDurationMinutes,
    String? notes,
    DateTime? priorityDate,
    bool clearPriorityDate = false,
    bool? archived,
    bool applyToFutureOccurrences = false,
  }) async {
    final response = await _apiClient.dio.patch<Map<String, dynamic>>('/tasks/$taskId', data: {
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (priority != null) 'priority': priority.value,
      if (category != null) 'category': category,
      if (status != null) 'status': status.value,
      if (dueAt != null) 'dueAt': dueAt.toIso8601String(),
      if (clearDueAt) 'dueAt': null,
      if (estimatedDurationMinutes != null) 'estimatedDurationMinutes': estimatedDurationMinutes,
      if (actualDurationMinutes != null) 'actualDurationMinutes': actualDurationMinutes,
      if (notes != null) 'notes': notes,
      if (priorityDate != null) 'priorityDate': priorityDate.toIso8601String(),
      if (clearPriorityDate) 'priorityDate': null,
      if (archived != null) 'archived': archived,
      if (applyToFutureOccurrences) 'applyToFutureOccurrences': true,
    });
    return PlannerTask.fromJson(response.data!);
  }

  Future<void> deleteTask(String taskId, {bool wholeSeries = false}) {
    return _apiClient.dio.delete<dynamic>('/tasks/$taskId', queryParameters: wholeSeries ? {'scope': 'series'} : null);
  }

  // --- Checklists ---

  Future<List<ChecklistItem>> listChecklistItems(String taskId) async {
    final response = await _apiClient.dio.get<List<dynamic>>('/tasks/$taskId/checklist-items');
    return response.data!.map((e) => ChecklistItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ChecklistItem> addChecklistItem(String taskId, String title) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/tasks/$taskId/checklist-items', data: {'title': title});
    return ChecklistItem.fromJson(response.data!);
  }

  Future<void> updateChecklistItem(String taskId, String itemId, {String? title, bool? completed, int? position}) {
    return _apiClient.dio.patch<dynamic>('/tasks/$taskId/checklist-items/$itemId', data: {
      if (title != null) 'title': title,
      if (completed != null) 'completed': completed,
      if (position != null) 'position': position,
    });
  }

  Future<void> deleteChecklistItem(String taskId, String itemId) {
    return _apiClient.dio.delete<dynamic>('/tasks/$taskId/checklist-items/$itemId');
  }

  // --- Events ---

  Future<List<PlannerEvent>> listEvents({DateTime? from, DateTime? to}) async {
    final response = await _apiClient.dio.get<List<dynamic>>('/events', queryParameters: {
      if (from != null) 'from': from.toIso8601String(),
      if (to != null) 'to': to.toIso8601String(),
    });
    return response.data!.map((e) => PlannerEvent.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<PlannerEvent> createEvent({
    required String title,
    String? description,
    required DateTime startsAt,
    DateTime? endsAt,
    bool allDay = false,
    String? location,
    String? category,
    String? notes,
    PlannerRecurrence? recurrence,
    DateTime? recurrenceEndDate,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/events', data: {
      'title': title,
      if (description != null) 'description': description,
      'startsAt': startsAt.toIso8601String(),
      if (endsAt != null) 'endsAt': endsAt.toIso8601String(),
      'allDay': allDay,
      if (location != null) 'location': location,
      if (category != null) 'category': category,
      if (notes != null) 'notes': notes,
      if (recurrence != null) 'recurrence': recurrence.toJson(),
      if (recurrenceEndDate != null) 'recurrenceEndDate': recurrenceEndDate.toIso8601String(),
    });
    return PlannerEvent.fromJson(response.data!);
  }

  Future<PlannerEvent> updateEvent(
    String eventId, {
    String? title,
    String? description,
    DateTime? startsAt,
    DateTime? endsAt,
    bool? allDay,
    String? location,
    String? category,
    String? notes,
  }) async {
    final response = await _apiClient.dio.patch<Map<String, dynamic>>('/events/$eventId', data: {
      if (title != null) 'title': title,
      if (description != null) 'description': description,
      if (startsAt != null) 'startsAt': startsAt.toIso8601String(),
      if (endsAt != null) 'endsAt': endsAt.toIso8601String(),
      if (allDay != null) 'allDay': allDay,
      if (location != null) 'location': location,
      if (category != null) 'category': category,
      if (notes != null) 'notes': notes,
    });
    return PlannerEvent.fromJson(response.data!);
  }

  Future<void> deleteEvent(String eventId, {bool wholeSeries = false}) {
    return _apiClient.dio.delete<dynamic>('/events/$eventId', queryParameters: wholeSeries ? {'scope': 'series'} : null);
  }

  // --- Time blocks ---

  Future<List<TimeBlock>> listTimeBlocks({DateTime? date, DateTime? from, DateTime? to}) async {
    final response = await _apiClient.dio.get<List<dynamic>>('/time-blocks', queryParameters: {
      if (date != null) 'date': date.toIso8601String().split('T').first,
      if (from != null) 'from': from.toIso8601String().split('T').first,
      if (to != null) 'to': to.toIso8601String().split('T').first,
    });
    return response.data!.map((e) => TimeBlock.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<TimeBlock> createTimeBlock({
    required String title,
    required DateTime date,
    required String startTime,
    required String endTime,
    String? category,
    String? notes,
    String? linkedTaskId,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/time-blocks', data: {
      'title': title,
      'date': date.toIso8601String().split('T').first,
      'startTime': startTime,
      'endTime': endTime,
      if (category != null) 'category': category,
      if (notes != null) 'notes': notes,
      if (linkedTaskId != null) 'linkedTaskId': linkedTaskId,
    });
    return TimeBlock.fromJson(response.data!);
  }

  Future<void> deleteTimeBlock(String blockId) {
    return _apiClient.dio.delete<dynamic>('/time-blocks/$blockId');
  }

  // --- Daily planning ---

  Future<DailyPlan> getDailyPlan(DateTime date) async {
    final dateStr = date.toIso8601String().split('T').first;
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/daily-plan/$dateStr');
    return DailyPlan.fromJson(response.data!);
  }

  Future<void> saveDailyPlanNotes(DateTime date, String notes) {
    final dateStr = date.toIso8601String().split('T').first;
    return _apiClient.dio.put<dynamic>('/daily-plan/$dateStr', data: {'notes': notes});
  }

  // --- Weekly review ---

  Future<WeeklyReview> getWeeklyReview(DateTime weekStart) async {
    final dateStr = weekStart.toIso8601String().split('T').first;
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/weekly-reviews/$dateStr');
    return WeeklyReview.fromJson(response.data!);
  }

  Future<void> saveWeeklyReview(DateTime weekStart, Map<String, String> reflection) {
    final dateStr = weekStart.toIso8601String().split('T').first;
    return _apiClient.dio.put<dynamic>('/weekly-reviews/$dateStr', data: {'reflection': reflection});
  }
}
