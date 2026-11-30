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

/// §12.1: "Write actions return an ai_action_proposal the user must
/// confirm in the UI." Nothing in this model is a write — confirming or
/// rejecting is a separate explicit call (AiRepository.confirmProposal /
/// rejectProposal), never implied by just showing this.
class AiActionProposal {
  AiActionProposal({required this.id, required this.proposalType, required this.payload});
  final String id;
  final String proposalType; // 'create_task' | 'create_goal'
  final Map<String, dynamic> payload;

  String? get taskTitle => proposalType == 'create_task' ? payload['title'] as String? : null;
  String? get title => payload['title'] as String?;

  factory AiActionProposal.fromJson(Map<String, dynamic> json) => AiActionProposal(
        id: json['id'] as String,
        proposalType: json['proposalType'] as String,
        payload: json['payload'] as Map<String, dynamic>,
      );
}

class AiAnswer {
  AiAnswer({required this.type, required this.message, this.dataUsed = const [], this.resources = const [], this.proposal});

  final String type; // 'crisis_response' | 'consent_required' | 'grounded_answer' | 'unsupported' | 'action_proposal'
  final String message;
  final List<String> dataUsed;
  final List<CrisisResource> resources;
  final AiActionProposal? proposal;

  factory AiAnswer.fromJson(Map<String, dynamic> json) => AiAnswer(
        type: json['type'] as String,
        message: json['message'] as String,
        dataUsed: (json['dataUsed'] as List<dynamic>?)?.cast<String>() ?? const [],
        resources: (json['resources'] as List<dynamic>?)
                ?.map((e) => CrisisResource.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        proposal: json['proposal'] == null ? null : AiActionProposal.fromJson(json['proposal'] as Map<String, dynamic>),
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

  Future<void> confirmProposal(String id) {
    return _apiClient.dio.post<dynamic>('/ai/proposals/$id/confirm');
  }

  Future<void> rejectProposal(String id) {
    return _apiClient.dio.post<dynamic>('/ai/proposals/$id/reject');
  }
}
