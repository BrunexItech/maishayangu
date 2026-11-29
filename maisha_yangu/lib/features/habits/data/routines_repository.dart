import '../../../core/network/api_client.dart';
import '../domain/routine_step.dart';

class Routine {
  Routine({
    required this.id,
    required this.name,
    this.description,
    required this.steps,
    required this.scheduleDays,
    this.startTime,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? description;
  final List<RoutineStep> steps;
  final List<int> scheduleDays; // 0=Sun..6=Sat, empty = every day
  final String? startTime; // 'HH:mm'
  final String status; // active|archived
  final DateTime createdAt;
  final DateTime updatedAt;

  int get estimatedDurationMinutes => steps.fold(0, (sum, s) => sum + (s.durationMinutes ?? 5));

  factory Routine.fromJson(Map<String, dynamic> json) => Routine(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        steps: (json['steps'] as List<dynamic>).map((e) => RoutineStep.fromJson(e as Map<String, dynamic>)).toList(),
        scheduleDays: (json['schedule_days'] as List<dynamic>).cast<int>(),
        startTime: json['start_time'] as String?,
        status: json['status'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse((json['updated_at'] as String?) ?? json['created_at'] as String),
      );
}

/// §10 Routines — reuses the backend's `routines` table (redesigned in
/// migration 0010 to hold ordered steps instead of a flat habit-id array).
class RoutinesRepository {
  RoutinesRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<List<Routine>> listRoutines() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/routines');
    return response.data!.map((e) => Routine.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Routine> getRoutine(String id) async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/routines/$id');
    return Routine.fromJson(response.data!);
  }

  Future<Routine> createRoutine({
    required String name,
    String? description,
    List<int> scheduleDays = const [],
    String? startTime,
    List<RoutineStep> steps = const [],
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/routines', data: {
      'name': name,
      if (description != null) 'description': description,
      'scheduleDays': scheduleDays,
      if (startTime != null) 'startTime': startTime,
      'steps': steps.map((s) => s.toJson()).toList(),
    });
    return Routine.fromJson(response.data!);
  }

  Future<Routine> updateRoutine(
    String id, {
    String? name,
    String? description,
    List<int>? scheduleDays,
    String? startTime,
    List<RoutineStep>? steps,
    String? status,
  }) async {
    final response = await _apiClient.dio.patch<Map<String, dynamic>>('/routines/$id', data: {
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (scheduleDays != null) 'scheduleDays': scheduleDays,
      if (startTime != null) 'startTime': startTime,
      if (steps != null) 'steps': steps.map((s) => s.toJson()).toList(),
      if (status != null) 'status': status,
    });
    return Routine.fromJson(response.data!);
  }

  Future<void> deleteRoutine(String id) {
    return _apiClient.dio.delete<dynamic>('/routines/$id');
  }
}
