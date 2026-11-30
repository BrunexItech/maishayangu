import '../../../core/network/api_client.dart';

/// §12.4 Notifications, Reminders & Smart Alerts: a detected alert the
/// backend computed from the user's own data (budget threshold, bill due
/// soon, habit streak at risk, overdue tasks) — not a push notification,
/// just an in-app inbox row.
class AppNotification {
  AppNotification({
    required this.id,
    required this.category,
    required this.alertType,
    required this.title,
    required this.body,
    required this.severity,
    required this.route,
    required this.createdAt,
    required this.readAt,
  });

  final String id;
  final String category; // 'finance' | 'habits' | 'planner' | 'goals' | 'system'
  final String alertType;
  final String title;
  final String body;
  final String severity; // 'info' | 'warning' | 'critical'
  final String? route;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isUnread => readAt == null;

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: json['id'] as String,
        category: json['category'] as String,
        alertType: json['alert_type'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        severity: json['severity'] as String,
        route: json['route'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        readAt: json['read_at'] == null ? null : DateTime.parse(json['read_at'] as String),
      );
}

class NotificationPreference {
  NotificationPreference({
    required this.category,
    required this.enabled,
    required this.quietHoursStart,
    required this.quietHoursEnd,
    required this.showContent,
  });

  final String category;
  final bool enabled;
  final String quietHoursStart;
  final String quietHoursEnd;
  final bool showContent;

  factory NotificationPreference.fromJson(Map<String, dynamic> json) => NotificationPreference(
        category: json['category'] as String,
        enabled: json['enabled'] as bool,
        quietHoursStart: (json['quiet_hours_start'] as String).substring(0, 5),
        quietHoursEnd: (json['quiet_hours_end'] as String).substring(0, 5),
        showContent: json['show_content'] as bool,
      );
}

/// Talks to backend/src/modules/notifications/router.ts (inbox) and
/// backend/src/modules/privacy/router.ts (per-category preferences, §4.1).
class NotificationsRepository {
  NotificationsRepository(this._apiClient);
  final ApiClient _apiClient;

  /// Runs the server-side smart-alert detectors; idempotent (dedup_key), so
  /// calling this every time the inbox opens is the intended usage.
  Future<void> refresh() {
    return _apiClient.dio.post<dynamic>('/notifications/refresh');
  }

  Future<List<AppNotification>> list({bool unreadOnly = false}) async {
    final response = await _apiClient.dio.get<List<dynamic>>(
      '/notifications',
      queryParameters: unreadOnly ? {'unreadOnly': 'true'} : null,
    );
    return response.data!.map((e) => AppNotification.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<int> unreadCount() async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/notifications/unread-count');
    return response.data!['count'] as int;
  }

  Future<void> markRead(String id) {
    return _apiClient.dio.post<dynamic>('/notifications/$id/read');
  }

  Future<void> markAllRead() {
    return _apiClient.dio.post<dynamic>('/notifications/read-all');
  }

  Future<void> dismiss(String id) {
    return _apiClient.dio.delete<dynamic>('/notifications/$id');
  }

  Future<List<NotificationPreference>> listPreferences() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/privacy/notification-preferences');
    return response.data!.map((e) => NotificationPreference.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> setPreference({
    required String category,
    required bool enabled,
    String? quietHoursStart,
    String? quietHoursEnd,
    bool? showContent,
  }) {
    return _apiClient.dio.put<dynamic>('/privacy/notification-preferences', data: {
      'category': category,
      'enabled': enabled,
      if (quietHoursStart != null) 'quietHoursStart': quietHoursStart,
      if (quietHoursEnd != null) 'quietHoursEnd': quietHoursEnd,
      if (showContent != null) 'showContent': showContent,
    });
  }
}
