import '../../../core/network/api_client.dart';

class Medication {
  Medication({required this.id, required this.name, this.doseInstructions, required this.status});
  final String id;
  final String name;
  final String? doseInstructions;
  final String status;

  factory Medication.fromJson(Map<String, dynamic> json) => Medication(
        id: json['id'] as String,
        name: json['name'] as String,
        doseInstructions: json['dose_instructions'] as String?,
        status: json['status'] as String,
      );
}

class Appointment {
  Appointment({required this.id, required this.title, this.facility, required this.scheduledAt, required this.status});
  final String id;
  final String title;
  final String? facility;
  final DateTime scheduledAt;
  final String status;

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
        id: json['id'] as String,
        title: json['title'] as String,
        facility: json['facility'] as String?,
        scheduledAt: DateTime.parse(json['scheduled_at'] as String),
        status: json['status'] as String,
      );
}

/// §7.2/§7.3. This module never prescribes, changes a dose or suggests a
/// substitution — it only records what the user (or their clinician) has
/// already decided.
class MedicationRepository {
  MedicationRepository(this._apiClient);
  final ApiClient _apiClient;

  Future<List<Medication>> listMedications() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/medications');
    return response.data!.map((e) => Medication.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Medication> createMedication({required String name, String? doseInstructions, List<String> times = const []}) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/medications', data: {
      'name': name,
      if (doseInstructions != null) 'doseInstructions': doseInstructions,
      'schedule': {'times': times, 'frequency': 'daily'},
    });
    return Medication.fromJson(response.data!);
  }

  Future<void> recordDose(String medicationId, String status) {
    return _apiClient.dio.post<dynamic>('/medications/$medicationId/events', data: {
      'scheduledAt': DateTime.now().toIso8601String(),
      'status': status,
    });
  }

  Future<void> pauseMedication(String medicationId) {
    return _apiClient.dio.post<dynamic>('/medications/$medicationId/pause');
  }

  Future<List<Appointment>> listAppointments() async {
    final response = await _apiClient.dio.get<List<dynamic>>('/appointments');
    return response.data!.map((e) => Appointment.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<Appointment> createAppointment({required String title, String? facility, required DateTime scheduledAt}) async {
    final response = await _apiClient.dio.post<Map<String, dynamic>>('/appointments', data: {
      'title': title,
      if (facility != null) 'facility': facility,
      'scheduledAt': scheduledAt.toIso8601String(),
    });
    return Appointment.fromJson(response.data!);
  }

  Future<void> completeAppointment(String appointmentId, {String? postVisitNotes}) {
    return _apiClient.dio.post<dynamic>('/appointments/$appointmentId/complete', data: {
      if (postVisitNotes != null) 'postVisitNotes': postVisitNotes,
    });
  }

  Future<void> cancelAppointment(String appointmentId) {
    return _apiClient.dio.post<dynamic>('/appointments/$appointmentId/cancel');
  }
}
