import 'dart:developer' as developer;

class LabReport {
  final String id;
  final String name;
  final DateTime date;
  final String? fileUrl;
  final String? reportData;
  final String reportType;
  final String patientId;
  final String visitId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  LabReport({
    required this.id,
    required this.name,
    required this.date,
    this.fileUrl,
    this.reportData,
    required this.reportType,
    required this.patientId,
    required this.visitId,
    this.createdAt,
    this.updatedAt,
  });

  factory LabReport.fromJson(Map<String, dynamic> json) {
    // Parse date
    DateTime date;
    try {
      if (json['date'] != null) {
        date = DateTime.parse(json['date'].toString());
      } else if (json['uploaded_at'] != null) {
        date = DateTime.parse(json['uploaded_at'].toString());
      } else if (json['created_at'] != null) {
        date = DateTime.parse(json['created_at'].toString());
      } else {
        date = DateTime.now();
      }
    } catch (e) {
      date = DateTime.now();
    }

    // Parse createdAt
    DateTime? createdAt;
    try {
      if (json['created_at'] != null) {
        createdAt = DateTime.parse(json['created_at'].toString());
      }
    } catch (e) {
      createdAt = null;
    }

    return LabReport(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? json['report_name'] ?? 'Lab Report',
      date: date,
      fileUrl: json['fileUrl'],
      reportData: json['fileData'] ?? json['reportData'] ?? json['report_data'],
      reportType: json['reportType'] ?? json['report_type'] ?? 'unknown',
      patientId:
          json['patientId']?.toString() ?? json['patient_id']?.toString() ?? '',
      visitId:
          json['visitId']?.toString() ?? json['visit_id']?.toString() ?? '',
      createdAt: createdAt,
      updatedAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'date': date.toIso8601String(),
      'fileUrl': fileUrl,
      'reportData': reportData,
      'reportType': reportType,
      'patientId': patientId,
      'visitId': visitId,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  // Helper method to clean base64 data
  String? getCleanBase64Data() {
    if (reportData == null || reportData!.isEmpty) {
      return null;
    }

    // Remove any whitespace or line breaks
    String cleaned = reportData!.replaceAll(RegExp(r'\s+'), '');

    // If it's a data URI, extract just the base64 part
    if (cleaned.startsWith('data:')) {
      final commaIndex = cleaned.indexOf(',');
      if (commaIndex != -1) {
        cleaned = cleaned.substring(commaIndex + 1);
      }
    }

    return cleaned.isEmpty ? null : cleaned;
  }

  @override
  String toString() {
    return 'LabReport(id: $id, name: $name, date: $date, reportType: $reportType, patientId: $patientId, visitId: $visitId)';
  }
}
