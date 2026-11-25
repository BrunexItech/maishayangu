import '../../../core/network/api_client.dart';
import '../../maisha_ai/data/ai_repository.dart' show CrisisResource;
import 'journal_crypto.dart';

class MoodLog {
  MoodLog({
    required this.scaleValue,
    required this.emotionTags,
    this.stressRating,
    this.energyRating,
    required this.occurredAt,
  });
  final int scaleValue;
  final List<String> emotionTags;
  final int? stressRating;
  final int? energyRating;
  final DateTime occurredAt;

  factory MoodLog.fromJson(Map<String, dynamic> json) => MoodLog(
        scaleValue: json['scale_value'] as int,
        emotionTags: (json['emotion_tags'] as List<dynamic>? ?? []).cast<String>(),
        stressRating: json['stress_rating'] as int?,
        energyRating: json['energy_rating'] as int?,
        occurredAt: DateTime.parse(json['occurred_at'] as String),
      );
}

/// A decrypted journal entry ready to show on screen. The server only ever
/// sees [JournalCrypto]'s ciphertext/nonce — see mental_wellness_repository
/// below and backend/src/modules/journal/router.ts.
class JournalEntry {
  JournalEntry({
    required this.id,
    required this.entryType,
    this.promptKey,
    required this.body,
    required this.occurredAt,
  });
  final String id;
  final String entryType; // 'journal' | 'gratitude'
  final String? promptKey;
  final String body;
  final DateTime occurredAt;
}

/// §10 Hisia: mood (with emotion tags/stress/energy), journaling (client-
/// side encrypted, §16.3 #4) and the shared crisis-resources list. Every
/// decrypt failure (e.g. a journal entry written before the local key
/// existed, or restored on a new device without it) surfaces as a normal
/// thrown exception — there is no fallback that silently shows garbled or
/// fabricated text in its place.
class MentalWellnessRepository {
  MentalWellnessRepository(this._apiClient, {JournalCrypto? crypto}) : _crypto = crypto ?? JournalCrypto();
  final ApiClient _apiClient;
  final JournalCrypto _crypto;

  Future<void> addMoodCheckIn({
    required int scaleValue,
    List<String> emotionTags = const [],
    int? stressRating,
    int? energyRating,
  }) {
    return _apiClient.dio.post<dynamic>('/mood-logs', data: {
      'scaleValue': scaleValue,
      'emotionTags': emotionTags,
      if (stressRating != null) 'stressRating': stressRating,
      if (energyRating != null) 'energyRating': energyRating,
      'occurredAt': DateTime.now().toIso8601String(),
    });
  }

  Future<List<MoodLog>> listMoodLogs() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/mood-logs');
    return response.data!.map((e) => MoodLog.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> addJournalEntry({
    required String entryType,
    String? promptKey,
    required String body,
  }) async {
    final encrypted = await _crypto.encrypt(body);
    await _apiClient.dio.post<dynamic>('/journal/entries', data: {
      'entryType': entryType,
      if (promptKey != null) 'promptKey': promptKey,
      'ciphertext': encrypted.ciphertext,
      'nonce': encrypted.nonce,
      'occurredAt': DateTime.now().toIso8601String(),
    });
  }

  Future<List<JournalEntry>> listJournalEntries() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/journal/entries');
    final entries = <JournalEntry>[];
    for (final raw in response.data!) {
      final json = raw as Map<String, dynamic>;
      final body = await _crypto.decrypt(ciphertext: json['ciphertext'] as String, nonce: json['nonce'] as String);
      entries.add(JournalEntry(
        id: json['id'] as String,
        entryType: json['entry_type'] as String,
        promptKey: json['prompt_key'] as String?,
        body: body,
        occurredAt: DateTime.parse(json['occurred_at'] as String),
      ));
    }
    return entries;
  }

  Future<void> updateJournalEntry(String id, String body) async {
    final encrypted = await _crypto.encrypt(body);
    await _apiClient.dio.patch<dynamic>('/journal/entries/$id', data: {
      'ciphertext': encrypted.ciphertext,
      'nonce': encrypted.nonce,
    });
  }

  Future<void> deleteJournalEntry(String id) {
    return _apiClient.dio.delete<dynamic>('/journal/entries/$id');
  }

  Future<List<CrisisResource>> getCrisisResources() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/crisis/resources');
    return response.data!.map((e) => CrisisResource.fromJson(e as Map<String, dynamic>)).toList();
  }
}
