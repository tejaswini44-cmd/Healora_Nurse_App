import 'package:healora/models/medical_record.dart';

class Patient {
  final String id;
  final String? patientId; // Add patientId field to handle the new format
  final String name;
  final int age;
  final String gender;
  final String phoneNumber;
  final String address;
  final String? emergencyContact;
  final String? photoUrl;
  final String? idProof;
  final DateTime? createdAt;
  final String? bloodGroup;
  final List<MedicalRecord>? medicalRecords;

  Patient({
    required this.id,
    this.patientId, // Make patientId optional
    required this.name,
    required this.age,
    required this.gender,
    required this.phoneNumber,
    required this.address,
    this.emergencyContact,
    this.photoUrl,
    this.idProof,
    this.createdAt,
    this.bloodGroup,
    this.medicalRecords,
  });

  factory Patient.fromJson(Map<String, dynamic> json) {
    // Handle medical records if they exist
    List<MedicalRecord>? medicalRecords;
    if (json['medicalRecords'] != null) {
      medicalRecords = (json['medicalRecords'] as List)
          .map((record) => MedicalRecord.fromJson(record))
          .toList();
    }

    // Parse createdAt date with error handling
    DateTime? createdAt;
    if (json['createdAt'] != null) {
      try {
        createdAt = DateTime.parse(json['createdAt'].toString());
      } catch (e) {
        print('Error parsing createdAt date: $e');
      }
    } else if (json['created_at'] != null) {
      try {
        createdAt = DateTime.parse(json['created_at'].toString());
      } catch (e) {
        print('Error parsing created_at date: $e');
      }
    }

    return Patient(
      id: json['id']?.toString() ?? '',
      patientId: json['patient_id']?.toString(), // Add patientId from JSON
      name: json['name'] ?? json['fullname'] ?? '',
      age: json['age'] is int
          ? json['age']
          : (int.tryParse(json['age']?.toString() ?? '0') ?? 0),
      gender: json['gender'] ?? 'Other',
      phoneNumber: json['phoneNumber'] ?? json['phone'] ?? '',
      address: json['address'] ?? '',
      emergencyContact: json['emergencyContact'] ?? json['emergency_contact'],
      photoUrl: json['photoUrl'] ?? json['profile_image'],
      idProof: json['idProof'] ?? json['id_proof_image'],
      createdAt: createdAt,
      bloodGroup: json['bloodGroup'] ?? json['blood_group'],
      medicalRecords: medicalRecords,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'patient_id': patientId, // Include patientId in JSON
      'name': name,
      'age': age,
      'gender': gender,
      'phoneNumber': phoneNumber,
      'address': address,
      'emergencyContact': emergencyContact,
      'photoUrl': photoUrl,
      'idProof': idProof,
      'createdAt': createdAt?.toIso8601String(),
      'bloodGroup': bloodGroup,
    };
  }

  // Get the display ID (prefer patientId if available, otherwise use id)
  String get displayId => patientId ?? id;
}
