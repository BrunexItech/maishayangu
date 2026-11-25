import '../../../core/network/api_client.dart';

/// Talks to backend/src/modules/health/router.ts hydration/sleep/mood/activity
/// endpoints (§9, §10 mood-only for this phase).
class WellnessRepository {
  WellnessRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<void> addHydration(int amountMl) {
    return _apiClient.dio.post<dynamic>('/hydration-logs', data: {
      'amountMl': amountMl,
      'occurredAt': DateTime.now().toIso8601String(),
    });
  }

  /// §9.3: daily total resets on the user's LOCAL date — passed explicitly
  /// so the server never has to guess the device's timezone.
  Future<int> getHydrationTotalToday() async {
    final localDate = DateTime.now().toIso8601String().substring(0, 10);
    final response = await _apiClient.dio
        .get<Map<String, dynamic>>('/hydration-logs/daily-total', queryParameters: {'localDate': localDate});
    return response.data!['totalMl'] as int;
  }

  /// §9.4: sessions crossing midnight are attributed to the wake date — the
  /// server computes this (backend/src/modules/health/domain.ts), the
  /// client only supplies its current UTC offset.
  Future<void> addSleep({required DateTime startedAt, required DateTime endedAt}) {
    return _apiClient.dio.post<dynamic>('/sleep-logs', data: {
      'startedAt': startedAt.toIso8601String(),
      'endedAt': endedAt.toIso8601String(),
      'utcOffsetMinutes': startedAt.timeZoneOffset.inMinutes,
    });
  }

  Future<void> addActivity({required String type, required int durationMinutes}) {
    return _apiClient.dio.post<dynamic>('/activity-logs', data: {
      'type': type,
      'durationMinutes': durationMinutes,
      'occurredAt': DateTime.now().toIso8601String(),
    });
  }

  /// §10: simple 5-face mood scale, never used to build a hidden score.
  Future<void> addMoodCheckIn(int scaleValue) {
    return _apiClient.dio.post<dynamic>('/mood-logs', data: {
      'scaleValue': scaleValue,
      'occurredAt': DateTime.now().toIso8601String(),
    });
  }
}
