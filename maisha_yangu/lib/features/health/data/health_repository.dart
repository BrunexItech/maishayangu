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
  MeasurementResult({required this.measurement, required this.classification, this.trendFlag = false});
  final HealthMeasurement measurement;
  final MeasurementClassification classification;
  final bool trendFlag;
}

class HealthMeasurement {
  HealthMeasurement({required this.id, required this.type, required this.valueJson, required this.measuredAt, this.context, this.notes});
  final String id;
  final String type;
  final Map<String, dynamic> valueJson;
  final DateTime measuredAt;
  final String? context;
  final String? notes;

  factory HealthMeasurement.fromJson(Map<String, dynamic> json) => HealthMeasurement(
        id: json['id'] as String,
        type: json['type'] as String,
        valueJson: json['value_json'] as Map<String, dynamic>,
        measuredAt: DateTime.parse(json['measured_at'] as String),
        context: json['context'] as String?,
        notes: json['notes'] as String?,
      );
}

/// Health Intelligence / Trend Detection — purely descriptive, never a
/// score. `hasEnoughData: false` means exactly that; the UI must show "not
/// enough data yet" rather than guessing a direction.
class BandedTrend {
  BandedTrend({required this.metric, required this.hasEnoughData, required this.flagged, this.message});
  final String metric;
  final bool hasEnoughData;
  final bool flagged;
  final String? message;

  factory BandedTrend.fromJson(Map<String, dynamic> json) => BandedTrend(
        metric: json['metric'] as String,
        hasEnoughData: json['hasEnoughData'] as bool,
        flagged: json['flagged'] as bool,
        message: json['message'] as String?,
      );
}

class DescriptiveTrend {
  DescriptiveTrend({required this.hasEnoughData, this.direction, this.recentAverage, this.priorAverage, this.changeFraction});
  final bool hasEnoughData;
  final String? direction; // 'increasing' | 'decreasing' | 'stable'
  final double? recentAverage;
  final double? priorAverage;
  final double? changeFraction;

  factory DescriptiveTrend.fromJson(Map<String, dynamic> json) => DescriptiveTrend(
        hasEnoughData: json['hasEnoughData'] as bool,
        direction: json['direction'] as String?,
        recentAverage: (json['recentAverage'] as num?)?.toDouble(),
        priorAverage: (json['priorAverage'] as num?)?.toDouble(),
        changeFraction: (json['changeFraction'] as num?)?.toDouble(),
      );
}

class HealthTrends {
  HealthTrends({required this.banded, required this.weight, required this.sleepDurationMinutes, required this.activityMinutes, required this.mood});
  final List<BandedTrend> banded;
  final DescriptiveTrend weight;
  final DescriptiveTrend sleepDurationMinutes;
  final DescriptiveTrend activityMinutes;
  final DescriptiveTrend mood;

  factory HealthTrends.fromJson(Map<String, dynamic> json) => HealthTrends(
        banded: (json['banded'] as List<dynamic>).map((e) => BandedTrend.fromJson(e as Map<String, dynamic>)).toList(),
        weight: DescriptiveTrend.fromJson(json['weight'] as Map<String, dynamic>),
        sleepDurationMinutes: DescriptiveTrend.fromJson(json['sleepDurationMinutes'] as Map<String, dynamic>),
        activityMinutes: DescriptiveTrend.fromJson(json['activityMinutes'] as Map<String, dynamic>),
        mood: DescriptiveTrend.fromJson(json['mood'] as Map<String, dynamic>),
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
    String? arm,
    String? position,
    String? notes,
  }) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/health/measurements/bp', data: {
      'systolic': systolic,
      'diastolic': diastolic,
      'measuredAt': measuredAt.toIso8601String(),
      if (arm != null) 'arm': arm,
      if (position != null) 'position': position,
      if (notes != null) 'notes': notes,
    });
    return MeasurementResult(
      measurement: HealthMeasurement.fromJson(response.data!['measurement'] as Map<String, dynamic>),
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
      measurement: HealthMeasurement.fromJson(response.data!['measurement'] as Map<String, dynamic>),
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
      measurement: HealthMeasurement.fromJson(response.data!['measurement'] as Map<String, dynamic>),
      classification: MeasurementClassification.fromJson(response.data!['classification'] as Map<String, dynamic>),
    );
  }

  Future<List<HealthMeasurement>> listMeasurements({String? type, DateTime? from, DateTime? to}) async {
    final response = await _apiClient.dio.get<List<dynamic>>(
      '/health/measurements',
      queryParameters: {
        if (type != null) 'type': type,
        if (from != null) 'from': from.toIso8601String(),
        if (to != null) 'to': to.toIso8601String(),
      },
    );
    return response.data!.map((e) => HealthMeasurement.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// §5 "allow editing and deletion" — the backend has no update endpoint
  /// for a measurement (its band/emergency classification is computed once,
  /// at write time, from the value given; editing a reading is modelled as
  /// delete-the-old-one, record-a-new-one, which also keeps that
  /// classification honest rather than stale).
  Future<void> deleteMeasurement(String id) {
    return _apiClient.dio.delete<dynamic>('/health/measurements/$id');
  }

  Future<HealthTrends> getTrends() async {
    final response = await _apiClient.dio.get<Map<String, dynamic>>('/health/trends');
    return HealthTrends.fromJson(response.data!);
  }
}
