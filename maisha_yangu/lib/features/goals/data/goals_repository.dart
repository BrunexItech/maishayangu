import '../../../core/network/api_client.dart';

class Goal {
  Goal({required this.id, required this.title, required this.progressMethod});
  final String id;
  final String title;
  final String progressMethod;

  factory Goal.fromJson(Map<String, dynamic> json) => Goal(
        id: json['id'] as String,
        title: json['title'] as String,
        progressMethod: json['progress_method'] as String,
      );
}

class GoalMilestone {
  GoalMilestone({required this.id, required this.title, required this.weight, required this.completed});
  final String id;
  final String title;
  final double weight;
  final bool completed;

  factory GoalMilestone.fromJson(Map<String, dynamic> json) => GoalMilestone(
        id: json['id'] as String,
        title: json['title'] as String,
        weight: double.parse(json['weight'].toString()),
        completed: json['completed_at'] != null,
      );
}

class GoalProgress {
  GoalProgress({required this.fraction, required this.method});
  final double fraction;
  final String method;

  factory GoalProgress.fromJson(Map<String, dynamic> json) =>
      GoalProgress(fraction: (json['fraction'] as num).toDouble(), method: json['method'] as String);
}

/// Talks to backend/src/modules/productivity/router.ts (§11.2). Progress is
/// always fetched from the server, never computed client-side, so the
/// "method in use" label the spec requires is always correct.
class GoalsRepository {
  GoalsRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<List<Goal>> listGoals() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/goals');
    return response.data!.map((e) => Goal.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<GoalMilestone>> listMilestones(String goalId) async {
    final response = await _apiClient.dio.get<List<dynamic>>('/goals/$goalId/milestones');
    return response.data!.map((e) => GoalMilestone.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Goal> createMilestoneGoal(String title) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/goals', data: {
      'title': title,
      'progressMethod': 'milestones',
    });
    return Goal.fromJson(response.data!);
  }

  Future<Map<String, dynamic>> addMilestone(String goalId, String title, {double weight = 1}) async {
    final response = await _apiClient.dio
        .post<Map<String, dynamic>>('/goals/$goalId/milestones', data: {'title': title, 'weight': weight});
    return response.data!;
  }

  Future<void> completeMilestone(String goalId, String milestoneId) {
    return _apiClient.dio.post<dynamic>('/goals/$goalId/milestones/$milestoneId/complete');
  }

  Future<GoalProgress> getProgress(String goalId) async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/goals/$goalId/progress');
    return GoalProgress.fromJson(response.data!);
  }

  /// §19 "link habits to goals" via the generic goal_links table.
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
}
