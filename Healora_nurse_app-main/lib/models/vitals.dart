import 'dart:developer' as developer;

class Vitals {
  final String id;
  final String patientId;
  final String visitId;
  final int? heartRate;
  final String? bloodPressure;
  final double? temperature;
  final double? weight;
  final double? height;
  final String? symptoms;
  final String? recordedBy;
  final DateTime? recordedAt;

  Vitals({
    required this.id,
    required this.patientId,
    required this.visitId,
    this.heartRate,
    this.bloodPressure,
    this.temperature,
    this.weight,
    this.height,
    this.symptoms,
    this.recordedBy,
    this.recordedAt,
  });

  factory Vitals.fromJson(Map<String, dynamic> json) {
    // Log the raw JSON for debugging
    developer.log('Creating Vitals from JSON: ${json['id']}', name: 'Vitals');

    // Handle patient_id as string
    String patientId = '';
    if (json['patient_id'] != null) {
      patientId = json['patient_id'].toString();
    } else if (json['patientId'] != null) {
      patientId = json['patientId'].toString();
    }

    // Handle visit_id as string
    String visitId = '';
    if (json['visit_id'] != null) {
      visitId = json['visit_id'].toString();
    } else if (json['visitId'] != null) {
      visitId = json['visitId'].toString();
    }

    // Parse heart rate
    int? heartRate;
    if (json['heartRate'] != null) {
      try {
        heartRate = int.parse(json['heartRate'].toString());
      } catch (e) {
        developer.log('Error parsing heart rate: $e', name: 'Vitals', error: e);
      }
    } else if (json['heart_rate'] != null) {
      try {
        heartRate = int.parse(json['heart_rate'].toString());
      } catch (e) {
        developer.log('Error parsing heart rate: $e', name: 'Vitals', error: e);
      }
    }

    // Parse blood pressure
    String? bloodPressure;
    if (json['bloodPressure'] != null) {
      bloodPressure = json['bloodPressure'].toString();
    } else if (json['blood_pressure'] != null) {
      bloodPressure = json['blood_pressure'].toString();
    }

    // Parse temperature
    double? temperature;
    if (json['temperature'] != null) {
      try {
        temperature = double.parse(json['temperature'].toString());
      } catch (e) {
        developer.log('Error parsing temperature: $e',
            name: 'Vitals', error: e);
      }
    }

    // Parse weight
    double? weight;
    if (json['weight'] != null) {
      try {
        weight = double.parse(json['weight'].toString());
      } catch (e) {
        developer.log('Error parsing weight: $e', name: 'Vitals', error: e);
      }
    }

    // Parse height
    double? height;
    if (json['height'] != null) {
      try {
        height = double.parse(json['height'].toString());
      } catch (e) {
        developer.log('Error parsing height: $e', name: 'Vitals', error: e);
      }
    }

    // Parse recorded_at
    DateTime? recordedAt;
    if (json['recorded_at'] != null) {
      try {
        recordedAt = DateTime.parse(json['recorded_at'].toString());
      } catch (e) {
        developer.log('Error parsing recorded_at: $e',
            name: 'Vitals', error: e);
      }
    } else if (json['recordedAt'] != null) {
      try {
        recordedAt = DateTime.parse(json['recordedAt'].toString());
      } catch (e) {
        developer.log('Error parsing recordedAt: $e', name: 'Vitals', error: e);
      }
    }

    return Vitals(
      id: json['id']?.toString() ?? '0',
      patientId: patientId,
      visitId: visitId,
      heartRate: heartRate,
      bloodPressure: bloodPressure,
      temperature: temperature,
      weight: weight,
      height: height,
      symptoms: json['symptoms'],
      recordedBy: json['recorded_by'] ?? json['recordedBy'],
      recordedAt: recordedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId,
      'visit_id': visitId,
      'heart_rate': heartRate,
      'blood_pressure': bloodPressure,
      'temperature': temperature,
      'weight': weight,
      'height': height,
      'symptoms': symptoms,
      'recorded_by': recordedBy,
      'recorded_at': recordedAt?.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'Vitals(id: $id, patientId: $patientId, visitId: $visitId, heartRate: $heartRate, bloodPressure: $bloodPressure, temperature: $temperature, weight: $weight, height: $height, symptoms: $symptoms)';
  }
}
