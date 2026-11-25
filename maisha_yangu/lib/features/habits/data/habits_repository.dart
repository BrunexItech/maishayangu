import '../../../core/network/api_client.dart';

class Habit {
  Habit({required this.id, required this.name, required this.streaksEnabled});

  final String id;
  final String name;
  final bool streaksEnabled;

  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
        id: json['id'] as String,
        name: json['name'] as String,
        streaksEnabled: json['streaks_enabled'] as bool,
      );
}

class StreakInfo {
  StreakInfo({required this.streaksEnabled, this.currentStreak, this.longestStreak});
  final bool streaksEnabled;
  final int? currentStreak;
  final int? longestStreak;

  factory StreakInfo.fromJson(Map<String, dynamic> json) => StreakInfo(
        streaksEnabled: json['streaksEnabled'] as bool,
        currentStreak: json['currentStreak'] as int?,
        longestStreak: json['longestStreak'] as int?,
      );
}

/// Talks to backend/src/modules/productivity/router.ts (§11.1).
class HabitsRepository {
  HabitsRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<List<Habit>> listHabits() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/habits');
    return response.data!.map((e) => Habit.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Habit> createDailyHabit(String name) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/habits', data: {
      'name': name,
      'frequency': {'type': 'daily'},
    });
    return Habit.fromJson(response.data!);
  }

  Future<void> logToday(String habitId, {required bool done}) {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    return _apiClient.dio.post<dynamic>('/habits/$habitId/logs', data: {
      'occurredOn': today,
      'status': done ? 'done' : 'skipped',
    });
  }

  Future<StreakInfo> getStreak(String habitId) async {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30)).toIso8601String().substring(0, 10);
    final response = await _apiClient.dio.get<Map<String, dynamic>>(
      '/habits/$habitId/streak',
      queryParameters: {'from': thirtyDaysAgo, 'to': today},
    );
    return StreakInfo.fromJson(response.data!);
  }
}
