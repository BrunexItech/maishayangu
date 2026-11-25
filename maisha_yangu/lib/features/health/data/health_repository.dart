import '../../../core/network/api_client.dart';

class MeasurementClassification {
  MeasurementClassification({required this.band, required this.emergency, this.message});
  final String band;
  final bool emergency;
  final String? message;

  factory MeasurementClassification.fromJson(Map<String, dynamic> json) => MeasurementClassification(
        band: json['band'] as String,
        emergency: json['emergency'] as bool,
        message: json['message'] as String?,
      );
}

class MeasurementResult {
  MeasurementResult({required this.classification, this.trendFlag = false});
  final MeasurementClassification classification;
  final bool trendFlag;
}

class HealthMeasurement {
  HealthMeasurement({required this.id, required this.type, required this.valueJson, required this.measuredAt});
  final String id;
  final String type;
  final Map<String, dynamic> valueJson;
  final DateTime measuredAt;

  factory HealthMeasurement.fromJson(Map<String, dynamic> json) => HealthMeasurement(
        id: json['id'] as String,
        type: json['type'] as String,
        valueJson: json['value_json'] as Map<String, dynamic>,
        measuredAt: DateTime.parse(json['measured_at'] as String),
      );
}

/// §7.1: never stores or shows a diagnosis — only the draft, non-diagnostic
/// classification the server computes from backend/src/modules/health/thresholds.ts.
class HealthRepository {
  HealthRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<MeasurementResult> recordBp({
    required int systolic,
    required int diastolic,
    required DateTime measuredAt,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/health/measurements/bp', data: {
      'systolic': systolic,
      'diastolic': diastolic,
      'measuredAt': measuredAt.toIso8601String(),
    });
    return MeasurementResult(
      classification: MeasurementClassification.fromJson(response.data!['classification'] as Map<String, dynamic>),
      trendFlag: response.data!['trendFlag'] as bool,
    );
  }

  Future<MeasurementResult> recordGlucose({
    required double mmolPerL,
    required String context,
    required DateTime measuredAt,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/health/measurements/glucose', data: {
      'mmolPerL': mmolPerL,
      'context': context,
      'measuredAt': measuredAt.toIso8601String(),
    });
    return MeasurementResult(
      classification: MeasurementClassification.fromJson(response.data!['classification'] as Map<String, dynamic>),
      trendFlag: response.data!['trendFlag'] as bool,
    );
  }

  Future<MeasurementResult> recordWeight({required double kg, required DateTime measuredAt}) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/health/measurements/weight', data: {
      'kg': kg,
      'measuredAt': measuredAt.toIso8601String(),
    });
    return MeasurementResult(
      classification: MeasurementClassification.fromJson(response.data!['classification'] as Map<String, dynamic>),
    );
  }

  Future<List<HealthMeasurement>> listMeasurements({String? type}) async {
    final response = await _apiClient.dio.get<List<dynamic>>(
      '/health/measurements',
      queryParameters: type != null ? {'type': type} : null,
    );
    return response.data!.map((e) => HealthMeasurement.fromJson(e as Map<String, dynamic>)).toList();
  }
}
