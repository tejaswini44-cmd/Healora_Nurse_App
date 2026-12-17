import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:developer' as developer;

class Medication {
  final int id;
  final int prescriptionId;
  final String name;
  final String? dosage;
  final String? frequency;
  final String? duration;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Medication({
    required this.id,
    required this.prescriptionId,
    required this.name,
    this.dosage,
    this.frequency,
    this.duration,
    this.createdAt,
    this.updatedAt,
  });

  factory Medication.fromJson(Map<String, dynamic> json) {
    // Parse dates
    DateTime? createdAt;
    if (json['created_at'] != null) {
      try {
        createdAt = DateTime.parse(json['created_at']);
      } catch (e) {
        developer.log('Error parsing created_at: $e',
            name: 'Medication', error: e);
      }
    }

    DateTime? updatedAt;
    if (json['updated_at'] != null) {
      try {
        updatedAt = DateTime.parse(json['updated_at']);
      } catch (e) {
        developer.log('Error parsing updated_at: $e',
            name: 'Medication', error: e);
      }
    }

    return Medication(
      id: json['id'] != null ? int.parse(json['id'].toString()) : 0,
      prescriptionId: json['prescription_id'] != null
          ? int.parse(json['prescription_id'].toString())
          : 0,
      name: json['name'] ?? '',
      dosage: json['dosage'],
      frequency: json['frequency'],
      duration: json['duration'],
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'prescription_id': prescriptionId,
      'name': name,
      'dosage': dosage,
      'frequency': frequency,
      'duration': duration,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
}

class Prescription {
  final String id;
  final String visitId;
  final String? diagnosis;
  final String? notes;
  final List<Medication>? medications;
  final bool hasImage;
  final String? imageUrl;
  final String? imageData;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  Prescription({
    required this.id,
    required this.visitId,
    this.diagnosis,
    this.notes,
    this.medications,
    this.hasImage = false,
    this.imageUrl,
    this.imageData,
    this.createdAt,
    this.updatedAt,
  });

  factory Prescription.fromJson(Map<String, dynamic> json) {
    // Log the raw JSON for debugging
    developer.log('Creating Prescription from JSON: ${json['id']}',
        name: 'Prescription');

    // Parse dates
    DateTime? createdAt;
    if (json['created_at'] != null || json['createdAt'] != null) {
      try {
        createdAt = DateTime.parse(json['created_at'] ?? json['createdAt']);
      } catch (e) {
        developer.log('Error parsing created_at: $e',
            name: 'Prescription', error: e);
      }
    }

    DateTime? updatedAt;
    if (json['updated_at'] != null || json['updatedAt'] != null) {
      try {
        updatedAt = DateTime.parse(json['updated_at'] ?? json['updatedAt']);
      } catch (e) {
        developer.log('Error parsing updated_at: $e',
            name: 'Prescription', error: e);
      }
    }

    // Parse medications if available
    List<Medication>? medications;
    if (json['medications'] != null) {
      try {
        medications = (json['medications'] as List)
            .map((item) => Medication.fromJson(item))
            .toList();
        developer.log('Successfully parsed ${medications.length} medications',
            name: 'Prescription');
      } catch (e) {
        developer.log('Error parsing medications: $e',
            name: 'Prescription', error: e);
      }
    }

    return Prescription(
      id: json['id'].toString(),
      visitId:
          json['visit_id']?.toString() ?? json['visitId']?.toString() ?? '',
      diagnosis: json['diagnosis'],
      notes: json['notes'],
      medications: medications,
      hasImage: json['hasImage'] == true ||
          json['imageUrl'] != null ||
          json['imageData'] != null,
      imageUrl: json['imageUrl'],
      imageData: json['imageData'] ?? json['image_data'],
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'visit_id': visitId,
      'diagnosis': diagnosis,
      'notes': notes,
      'medications': medications?.map((m) => m.toJson()).toList(),
      'hasImage': hasImage,
      'imageUrl': imageUrl,
      'imageData': imageData,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
}
