import '../../../core/network/api_client.dart';

class PlannerTask {
  PlannerTask({required this.id, required this.title, required this.status, this.dueAt});
  final String id;
  final String title;
  final String status;
  final DateTime? dueAt;

  factory PlannerTask.fromJson(Map<String, dynamic> json) => PlannerTask(
        id: json['id'] as String,
        title: json['title'] as String,
        status: json['status'] as String,
        dueAt: json['due_at'] != null ? DateTime.parse(json['due_at'] as String) : null,
      );
}

/// §11.3: tasks work without any other module enabled.
class TasksRepository {
  TasksRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<List<PlannerTask>> listTasks() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/tasks');
    return response.data!.map((e) => PlannerTask.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> createTask({required String title, DateTime? dueAt}) {
    return _apiClient.dio.post<dynamic>('/tasks', data: {
      'title': title,
      if (dueAt != null) 'dueAt': dueAt.toIso8601String(),
    });
  }

  Future<void> completeTask(String taskId) {
    return _apiClient.dio.post<dynamic>('/tasks/$taskId/complete');
  }
}
