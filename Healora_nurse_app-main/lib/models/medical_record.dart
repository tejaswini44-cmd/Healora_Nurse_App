import 'package:healora/models/lab_report.dart';
import 'package:healora/models/prescription.dart';
import 'package:healora/models/vitals.dart';

class MedicalRecord {
  final String id;
  final String patientId;
  final DateTime visitDate;
  final String? visitTime; // Added to store the raw visit time string
  final String? diagnosis;
  final String? notes;
  final String? symptoms;
  final Vitals? vitals;
  final List<LabReport>? labReports;
  final List<Prescription>? prescriptions;

  MedicalRecord({
    required this.id,
    required this.patientId,
    required this.visitDate,
    this.visitTime,
    this.diagnosis,
    this.notes,
    this.symptoms,
    this.vitals,
    this.labReports,
    this.prescriptions,
  });

  factory MedicalRecord.fromJson(Map<String, dynamic> json) {
    // Parse the visit date
    DateTime visitDate;
    try {
      if (json['visitDate'] != null) {
        visitDate = DateTime.parse(json['visitDate']);
      } else if (json['visit_date'] != null) {
        // Handle different date formats
        final dateStr = json['visit_date'];
        if (dateStr is String) {
          visitDate = DateTime.parse(dateStr);
        } else {
          visitDate = DateTime.now(); // Fallback
        }
      } else {
        visitDate = DateTime.now(); // Fallback
      }

      // If we have a separate visit_time field, try to incorporate it into the visitDate
      if (json['visit_time'] != null && json['visit_time'] is String) {
        final timeStr = json['visit_time'];
        try {
          final timeParts = timeStr.split(':');
          if (timeParts.length >= 2) {
            final hour = int.parse(timeParts[0]);
            final minute = int.parse(timeParts[1]);
            final second = timeParts.length > 2 ? int.parse(timeParts[2]) : 0;

            visitDate = DateTime(
              visitDate.year,
              visitDate.month,
              visitDate.day,
              hour,
              minute,
              second,
            );
          }
        } catch (e) {
          print('Error parsing visit_time: $e');
        }
      }
    } catch (e) {
      print('Error parsing visitDate: $e');
      visitDate = DateTime.now(); // Fallback
    }

    // Parse vitals if available
    Vitals? vitals;
    if (json['vitals'] != null) {
      vitals = Vitals.fromJson(json['vitals']);
    }

    // Parse lab reports if available
    List<LabReport>? labReports;
    if (json['labReports'] != null) {
      labReports = (json['labReports'] as List)
          .map((report) => LabReport.fromJson(report))
          .toList();
    }

    // Parse prescriptions if available
    List<Prescription>? prescriptions;
    if (json['prescriptions'] != null) {
      prescriptions = (json['prescriptions'] as List)
          .map((prescription) => Prescription.fromJson(prescription))
          .toList();
    }

    return MedicalRecord(
      id: json['id']?.toString() ?? '',
      patientId:
          json['patient_id']?.toString() ?? json['patientId']?.toString() ?? '',
      visitDate: visitDate,
      visitTime: json['visit_time']?.toString(),
      diagnosis: json['diagnosis'],
      notes: json['notes'],
      symptoms: json['symptoms'],
      vitals: vitals,
      labReports: labReports,
      prescriptions: prescriptions,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patientId': patientId,
      'visitDate': visitDate.toIso8601String(),
      'visitTime': visitTime,
      'diagnosis': diagnosis,
      'notes': notes,
      'symptoms': symptoms,
      'vitals': vitals?.toJson(),
      'labReports': labReports?.map((report) => report.toJson()).toList(),
      'prescriptions':
          prescriptions?.map((prescription) => prescription.toJson()).toList(),
    };
  }
}
