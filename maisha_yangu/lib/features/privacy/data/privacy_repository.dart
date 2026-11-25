import '../../../core/network/api_client.dart';

class ConsentRecord {
  ConsentRecord({required this.category, required this.granted});
  final String category;
  final bool granted;

  factory ConsentRecord.fromJson(Map<String, dynamic> json) => ConsentRecord(
        category: json['category'] as String,
        granted: json['revoked_at'] == null,
      );
}

/// Talks to backend/src/modules/privacy/router.ts (§4.1, §13.2, §13.3).
class PrivacyRepository {
  PrivacyRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<List<ConsentRecord>> listConsent() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/privacy/consent');
    return response.data!.map((e) => ConsentRecord.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> grantConsent(String category) {
    return _apiClient.dio.post<dynamic>('/privacy/consent/grant', data: {'category': category, 'version': '1'});
  }

  Future<void> revokeConsent(String category) {
    return _apiClient.dio.post<dynamic>('/privacy/consent/$category/revoke');
  }

  /// §13.2: data export. Returns per-category record counts — showing the
  /// user what would be exported — rather than writing a file to disk, which
  /// would need platform file/share plumbing not yet in this build (tracked
  /// in docs/architecture/roadmap.md rather than faked here).
  Future<Map<String, int>> exportSummary() async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/privacy/export');
    return response.data!.map((key, value) => MapEntry(key, (value as List).length));
  }

  Future<void> deleteAccount() {
    return _apiClient.dio.post<dynamic>('/privacy/delete-account');
  }
}
