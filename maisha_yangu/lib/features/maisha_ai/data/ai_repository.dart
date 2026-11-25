import '../../../core/network/api_client.dart';

/// Shared with the Hisia crisis screen (features/mental_wellness) — both
/// read the same backend/src/modules/ai/safety.ts list, one from
/// GET /crisis/resources and one via an AI crisis response, so this is the
/// one model shape for it rather than two that could drift apart.
class CrisisResource {
  CrisisResource({required this.service, required this.contact, this.notes});
  final String service;
  final String contact;
  final String? notes;

  factory CrisisResource.fromJson(Map<String, dynamic> json) => CrisisResource(
        service: json['service'] as String,
        contact: json['contact'] as String,
        notes: (json['notes'] as String?)?.isEmpty ?? true ? null : json['notes'] as String,
      );
}

class AiAnswer {
  AiAnswer({required this.type, required this.message, this.dataUsed = const [], this.resources = const []});

  final String type; // 'crisis_response' | 'consent_required' | 'grounded_answer' | 'unsupported'
  final String message;
  final List<String> dataUsed;
  final List<CrisisResource> resources;

  factory AiAnswer.fromJson(Map<String, dynamic> json) => AiAnswer(
        type: json['type'] as String,
        message: json['message'] as String,
        dataUsed: (json['dataUsed'] as List<dynamic>?)?.cast<String>() ?? const [],
        resources: (json['resources'] as List<dynamic>?)
                ?.map((e) => CrisisResource.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );
}

/// §12.1: talks to backend/src/modules/ai/router.ts. No general chat is
/// claimed here — the UI must reflect exactly what the three response
/// types mean, same as the backend's own honesty about not having a wired
/// LLM provider yet (docs/product/open_decisions.md #6).
class AiRepository {
  AiRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<AiAnswer> ask(String question) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/ai/ask', data: {'question': question});
    return AiAnswer.fromJson(response.data!);
  }
}
