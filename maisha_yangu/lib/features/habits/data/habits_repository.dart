import '../../../core/network/api_client.dart';
import '../domain/habit_frequency.dart';

class Habit {
  Habit({
    required this.id,
    required this.name,
    this.category,
    this.description,
    required this.frequency,
    required this.streaksEnabled,
    required this.streakGraceDaysPerWeek,
    required this.status,
    required this.trackingType,
    this.targetValue,
    this.targetUnit,
    this.icon,
    this.scheduleTime,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? category;
  final String? description;
  final HabitFrequency frequency;
  final bool streaksEnabled;
  final int streakGraceDaysPerWeek;
  final String status; // active|paused|archived
  final String trackingType; // simple|numeric|duration
  final double? targetValue;
  final String? targetUnit;
  final String? icon;
  final String? scheduleTime; // 'morning'|'afternoon'|'evening'|'anytime'|'HH:mm'
  final DateTime createdAt;
  final DateTime updatedAt;

  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
        id: json['id'] as String,
        name: json['name'] as String,
        category: json['category'] as String?,
        description: json['description'] as String?,
        frequency: HabitFrequency.fromJson(json['frequency'] as Map<String, dynamic>),
        streaksEnabled: json['streaks_enabled'] as bool,
        streakGraceDaysPerWeek: json['streak_grace_days_per_week'] as int,
        status: json['status'] as String,
        trackingType: json['tracking_type'] as String? ?? 'simple',
        targetValue: (json['target_value'] as num?)?.toDouble(),
        targetUnit: json['target_unit'] as String?,
        icon: json['icon'] as String?,
        scheduleTime: json['schedule_time'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse((json['updated_at'] as String?) ?? json['created_at'] as String),
      );
}

class HabitLog {
  HabitLog({required this.occurredOn, required this.status, this.value});
  final DateTime occurredOn;
  final String status; // done|skipped
  final double? value;

  factory HabitLog.fromJson(Map<String, dynamic> json) => HabitLog(
        occurredOn: DateTime.parse(json['occurred_on'] as String),
        status: json['status'] as String,
        value: (json['value'] as num?)?.toDouble(),
      );
}

class StreakInfo {
  StreakInfo({required this.streaksEnabled, this.currentStreak, this.longestStreak});
  final bool streaksEnabled;
  final int? currentStreak;
  final int? longestStreak;
}

/// §18: habit definitions and completion logs are reused as-is from the
/// existing backend productivity module — never duplicated locally.
class HabitsRepository {
  HabitsRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<List<Habit>> listHabits({String? status}) async {
    final response = await _apiClient.dio.get<List<dynamic>>(
      '/habits',
      queryParameters: {if (status != null) 'status': status},
    );
    return response.data!.map((e) => Habit.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Habit> getHabit(String id) async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/habits/$id');
    return Habit.fromJson(response.data!);
  }

  Future<Habit> createHabit({
    required String name,
    String? category,
    String? description,
    required HabitFrequency frequency,
    bool streaksEnabled = true,
    int streakGraceDaysPerWeek = 1,
    String trackingType = 'simple',
    double? targetValue,
    String? targetUnit,
    String? icon,
    String? scheduleTime,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/habits', data: {
      'name': name,
      if (category != null) 'category': category,
      if (description != null) 'description': description,
      'frequency': frequency.toJson(),
      'streaksEnabled': streaksEnabled,
      'streakGraceDaysPerWeek': streakGraceDaysPerWeek,
      'trackingType': trackingType,
      if (targetValue != null) 'targetValue': targetValue,
      if (targetUnit != null) 'targetUnit': targetUnit,
      if (icon != null) 'icon': icon,
      if (scheduleTime != null) 'scheduleTime': scheduleTime,
    });
    return Habit.fromJson(response.data!);
  }

  Future<Habit> updateHabit(
    String id, {
    String? name,
    String? category,
    String? description,
    HabitFrequency? frequency,
    bool? streaksEnabled,
    int? streakGraceDaysPerWeek,
    String? status,
    String? trackingType,
    double? targetValue,
    String? targetUnit,
    String? icon,
    String? scheduleTime,
  }) async {
    final response = await _apiClient.dio.patch<Map<String, dynamic>>('/habits/$id', data: {
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (description != null) 'description': description,
      if (frequency != null) 'frequency': frequency.toJson(),
      if (streaksEnabled != null) 'streaksEnabled': streaksEnabled,
      if (streakGraceDaysPerWeek != null) 'streakGraceDaysPerWeek': streakGraceDaysPerWeek,
      if (status != null) 'status': status,
      if (trackingType != null) 'trackingType': trackingType,
      if (targetValue != null) 'targetValue': targetValue,
      if (targetUnit != null) 'targetUnit': targetUnit,
      if (icon != null) 'icon': icon,
      if (scheduleTime != null) 'scheduleTime': scheduleTime,
    });
    return Habit.fromJson(response.data!);
  }

  Future<void> deleteHabit(String id) {
    return _apiClient.dio.delete<dynamic>('/habits/$id');
  }

  /// §6 "update the habit's history... persist the record" — [occurredOn]
  /// defaults to today but can be any date, which is what lets the Habit
  /// Details/Calendar screens correct a historical entry (§9) rather than
  /// only ever recording "today".
  Future<void> logHabit(String habitId, {required DateTime occurredOn, required bool done, double? value}) {
    return _apiClient.dio.post<dynamic>('/habits/$habitId/logs', data: {
      'occurredOn': occurredOn.toIso8601String(),
      'status': done ? 'done' : 'skipped',
      if (value != null) 'value': value,
    });
  }

  Future<List<HabitLog>> listHabitLogs(String habitId, {DateTime? from, DateTime? to}) async {
    final response = await _apiClient.dio.get<List<dynamic>>(
      '/habits/$habitId/logs',
      queryParameters: {
        if (from != null) 'from': from.toIso8601String().substring(0, 10),
        if (to != null) 'to': to.toIso8601String().substring(0, 10),
      },
    );
    return response.data!.map((e) => HabitLog.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<StreakInfo> getStreak(String habitId, {DateTime? from, DateTime? to}) async {
    final toDate = to ?? DateTime.now();
    final fromDate = from ?? toDate.subtract(const Duration(days: 30));
    final response = await _apiClient.dio.get<Map<String, dynamic>>(
      '/habits/$habitId/streak',
      queryParameters: {
        'from': fromDate.toIso8601String().substring(0, 10),
        'to': toDate.toIso8601String().substring(0, 10),
      },
    );
    final data = response.data!;
    return StreakInfo(
      streaksEnabled: data['streaksEnabled'] as bool,
      currentStreak: data['currentStreak'] as int?,
      longestStreak: data['longestStreak'] as int?,
    );
  }
}
