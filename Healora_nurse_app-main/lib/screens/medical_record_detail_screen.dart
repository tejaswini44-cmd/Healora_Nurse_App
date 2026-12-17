import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer;
// import 'dart:io'; // No longer needed if not saving files
// import 'dart:typed_data'; // Still needed for base64
// import 'package:path_provider/path_provider.dart'; // No longer needed
// import 'package:http/http.dart' as http; // No longer needed if NetworkImageWithAuth is sufficient
// import 'package:open_filex/open_filex.dart'; // No longer needed

// You need to ensure StorageService is correctly imported and has a way to get the token
// For example, if it's an instance method or a different static method.
// I will assume for now that NetworkImageWithAuth handles token internally or you have a way to pass it.
// import 'package:healora/services/storage_service.dart';

import '../models/medical_record.dart';
import '../models/vitals.dart';
import '../models/prescription.dart';
import '../models/lab_report.dart';
import '../models/patient.dart';
import '../utils/network_image_with_auth.dart'; // Crucial for authenticated images from URL
import '../utils/image_utils.dart';
import '../utils/math.dart';

class MedicalRecordDetailScreen extends StatefulWidget {
  final Patient patient;
  final MedicalRecord medicalRecord;
  final Color primaryColor;

  const MedicalRecordDetailScreen({
    Key? key,
    required this.patient,
    required this.medicalRecord,
    required this.primaryColor,
  }) : super(key: key);

  @override
  State<MedicalRecordDetailScreen> createState() =>
      _MedicalRecordDetailScreenState();
}

class _MedicalRecordDetailScreenState extends State<MedicalRecordDetailScreen> {
  bool _isLoading = false;
  // No longer need specific download tracking state if just viewing images directly
  // Map<String, bool> _isDownloadingReport = {};
  // Map<String, String> _downloadProgress = {};

  String _formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return 'N/A';
    return DateFormat('MMM dd, yyyy - hh:mm a').format(dateTime);
  }

  String _formatDate(DateTime? dateTime) {
    if (dateTime == null) return 'N/A';
    return DateFormat('MMM dd, yyyy').format(dateTime);
  }

  String _calculateBMI(Vitals? vitals) {
    if (vitals == null || vitals.height == null || vitals.weight == null) {
      return 'N/A';
    }
    try {
      final bmi = MathUtils.calculateBMI(vitals.weight!, vitals.height!);
      return bmi.toStringAsFixed(1);
    } catch (e) {
      developer.log('Error calculating BMI: $e',
          name: 'MedicalRecordDetailScreen');
      return 'Error';
    }
  }

  String _getBMICategory(String bmi) {
    if (bmi == 'N/A' || bmi == 'Error') return '';
    try {
      final bmiValue = double.parse(bmi);
      return MathUtils.getBMICategory(bmiValue);
    } catch (e) {
      return '';
    }
  }

  Color _getBMICategoryColor(String category) {
    switch (category) {
      case 'Underweight':
        return const Color(0xFF4FC3F7);
      case 'Normal':
        return const Color(0xFF66BB6A);
      case 'Overweight':
        return const Color(0xFFFFB74D);
      case 'Obese':
        return const Color(0xFFEF5350);
      default:
        return Colors.grey;
    }
  }

  // Simplified to view lab reports (images) directly
  Future<void> _viewLabReportImage(LabReport report) async {
    final BuildContext currentContext = context;

    if (report.reportData != null) {
      // Has base64 data
      _viewBase64LabReport(report);
      return;
    }

    if (report.fileUrl != null && report.fileUrl!.isNotEmpty) {
      // Has a URL, assume it's an image
      if (!currentContext.mounted) return;
      Navigator.push(
        currentContext,
        MaterialPageRoute(
          builder: (context) => Scaffold(
            backgroundColor: Colors.black,
            appBar: AppBar(
              title: Text(report.name.isNotEmpty ? report.name : 'Lab Report'),
              backgroundColor: widget.primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              centerTitle: true,
            ),
            body: Center(
              child: InteractiveViewer(
                panEnabled: true,
                boundaryMargin: const EdgeInsets.all(20),
                minScale: 0.5,
                maxScale: 4,
                child: Image(
                  image: NetworkImageWithAuth(
                      report.fileUrl!), // Use NetworkImageWithAuth
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                loadingProgress.expectedTotalBytes!
                            : null,
                        color: widget.primaryColor,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    developer.log(
                        'Error loading lab report image from URL: $error',
                        name: 'MedicalRecordDetailScreen');
                    return const Center(
                      child: Text(
                        'Failed to load lab report image.',
                        style: TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
      return;
    }

    // If neither reportData nor fileUrl is available
    if (!currentContext.mounted) return;
    ScaffoldMessenger.of(currentContext).showSnackBar(
      SnackBar(
        content: const Text('No viewable file available for this report.'),
        backgroundColor: Colors.red[400],
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _viewBase64LabReport(LabReport report) {
    if (report.reportData == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            title: Text(report.name.isNotEmpty ? report.name : 'Lab Report'),
            backgroundColor: widget.primaryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
          ),
          body: Center(
            child: InteractiveViewer(
              panEnabled: true,
              boundaryMargin: const EdgeInsets.all(20),
              minScale: 0.5,
              maxScale: 4,
              child: ImageUtils.buildImageFromBase64(
                report.reportData!,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _viewPrescriptionImage(Prescription prescription) {
    if (prescription.imageUrl == null && prescription.imageData == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('No prescription image available'),
          backgroundColor: Colors.red[400],
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            title: const Text('Prescription'),
            backgroundColor: widget.primaryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
          ),
          body: Center(
            child: InteractiveViewer(
              panEnabled: true,
              boundaryMargin: const EdgeInsets.all(20),
              minScale: 0.5,
              maxScale: 4,
              child: prescription.imageUrl != null
                  ? Image(
                      image: NetworkImageWithAuth(prescription.imageUrl!),
                      fit: BoxFit.contain,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(
                          child: CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                                : null,
                            color: widget.primaryColor,
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child: Text(
                            'Failed to load image',
                            style: TextStyle(color: Colors.white),
                          ),
                        );
                      },
                    )
                  : ImageUtils.buildImageFromBase64(
                      prescription.imageData!,
                      fit: BoxFit.contain,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visit = widget.medicalRecord;
    final vitals = visit.vitals;
    final labReports = visit.labReports ?? [];
    final prescriptions = visit.prescriptions ?? [];

    final bmi = _calculateBMI(vitals);
    final bmiCategory = _getBMICategory(bmi);
    final bmiColor = _getBMICategoryColor(bmiCategory);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFE),
      appBar: AppBar(
        title: const Text('Visit Details',
            style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: widget.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                  color: widget.primaryColor, strokeWidth: 3))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Patient info card (UI unchanged from your version)
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          widget.primaryColor,
                          widget.primaryColor.withOpacity(0.8)
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                            color: widget.primaryColor.withOpacity(0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 8))
                      ],
                    ),
                    padding: const EdgeInsets.all(24.0),
                    margin: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(15)),
                            child: const Icon(Icons.person_outline,
                                color: Colors.white, size: 28),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(widget.patient.name,
                                    style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white),
                                    overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 4),
                                Text('ID: ${widget.patient.displayId}',
                                    style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.white.withOpacity(0.9))),
                              ])),
                        ]),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12)),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.calendar_today_outlined,
                                color: Colors.white, size: 16),
                            const SizedBox(width: 8),
                            Flexible(
                                child: Text(_formatDateTime(visit.visitDate),
                                    style: const TextStyle(
                                        fontSize: 14,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w500),
                                    overflow: TextOverflow.ellipsis)),
                          ]),
                        ),
                      ],
                    ),
                  ),

                  // Vitals section (UI unchanged from your version)
                  if (vitals != null) ...[
                    const SectionHeader(
                        title: 'Vitals', icon: Icons.monitor_heart_outlined),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 4))
                        ],
                      ),
                      padding: const EdgeInsets.all(20.0),
                      margin: const EdgeInsets.only(bottom: 24),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (vitals.heartRate != null) ...[
                              VitalRow(
                                  icon: Icons.favorite_border,
                                  iconColor: const Color(0xFFE53E3E),
                                  title: 'Heart Rate',
                                  value: '${vitals.heartRate} bpm'),
                              const Divider(height: 24, thickness: 0.5)
                            ],
                            if (vitals.bloodPressure != null &&
                                vitals.bloodPressure!.isNotEmpty) ...[
                              VitalRow(
                                  icon: Icons.speed_outlined,
                                  iconColor: const Color(0xFF3182CE),
                                  title: 'Blood Pressure',
                                  value: vitals.bloodPressure!),
                              const Divider(height: 24, thickness: 0.5)
                            ],
                            if (vitals.temperature != null) ...[
                              VitalRow(
                                  icon: Icons.thermostat_outlined,
                                  iconColor: const Color(0xFFFF8C00),
                                  title: 'Temperature',
                                  value: '${vitals.temperature}°C'),
                              const Divider(height: 24, thickness: 0.5)
                            ],
                            if (vitals.weight != null) ...[
                              VitalRow(
                                  icon: Icons.monitor_weight_outlined,
                                  iconColor: const Color(0xFF38A169),
                                  title: 'Weight',
                                  value: '${vitals.weight} kg'),
                              const Divider(height: 24, thickness: 0.5)
                            ],
                            if (vitals.height != null) ...[
                              VitalRow(
                                  icon: Icons.height_outlined,
                                  iconColor: const Color(0xFF805AD5),
                                  title: 'Height',
                                  value: '${vitals.height} cm'),
                              const Divider(height: 24, thickness: 0.5)
                            ],
                            if (vitals.height != null &&
                                vitals.weight != null) ...[
                              VitalRow(
                                  icon: Icons.scale_outlined,
                                  iconColor: bmiColor,
                                  title: 'BMI',
                                  value:
                                      '$bmi ${bmiCategory.isNotEmpty ? "($bmiCategory)" : ""}',
                                  valueColor: bmiColor),
                              if (vitals.symptoms == null ||
                                  vitals.symptoms!.isEmpty)
                                const SizedBox.shrink()
                              else
                                const Divider(height: 24, thickness: 0.5)
                            ],
                            if (vitals.symptoms != null &&
                                vitals.symptoms!.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                    color: const Color(0xFFF7FAFF),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: const Color(0xFFE2E8F0),
                                        width: 1)),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Row(children: [
                                        Icon(Icons.sick_outlined,
                                            color: Color(0xFF4A5568), size: 18),
                                        SizedBox(width: 8),
                                        Text('Symptoms',
                                            style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF2D3748)))
                                      ]),
                                      const SizedBox(height: 8),
                                      Text(vitals.symptoms!,
                                          style: const TextStyle(
                                              fontSize: 14,
                                              color: Color(0xFF4A5568),
                                              height: 1.5)),
                                    ]),
                              ),
                            ],
                          ]),
                    ),
                  ],

                  // Lab Reports section - onTap now calls _viewLabReportImage
                  if (labReports.isNotEmpty) ...[
                    const SectionHeader(
                        title: 'Lab Reports', icon: Icons.science_outlined),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 4))
                        ],
                      ),
                      margin: const EdgeInsets.only(bottom: 24),
                      child: ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: labReports.length,
                        separatorBuilder: (context, index) => const Divider(
                            height: 1,
                            indent: 20,
                            endIndent: 20,
                            thickness: 0.5),
                        itemBuilder: (context, index) {
                          final report = labReports[index];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            leading: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                  color:
                                      const Color(0xFF3182CE).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12)),
                              child: const Icon(Icons.description_outlined,
                                  color: Color(0xFF3182CE), size: 20),
                            ),
                            title: Text(report.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                    color: Color(0xFF2D3748)),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis),
                            subtitle: Text(_formatDate(report.date),
                                style: TextStyle(
                                    color: Colors.grey[600], fontSize: 13)),
                            trailing: Container(
                              // Simplified trailing, no download indicator needed for this approach
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                  color: widget.primaryColor.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8)),
                              child: Icon(Icons.visibility_outlined,
                                  color: widget.primaryColor, size: 18),
                            ),
                            onTap: () => _viewLabReportImage(
                                report), // Changed to new method
                          );
                        },
                      ),
                    ),
                  ],

                  // Prescriptions section (UI unchanged from your version)
                  if (prescriptions.isNotEmpty) ...[
                    const SectionHeader(
                        title: 'Prescriptions',
                        icon: Icons.medication_outlined),
                    ...prescriptions.map((prescription) => Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.grey.withOpacity(0.1),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4))
                            ],
                          ),
                          padding: const EdgeInsets.all(20.0),
                          margin: const EdgeInsets.only(bottom: 16),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (prescription.diagnosis != null &&
                                    prescription.diagnosis!.isNotEmpty) ...[
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                        color: const Color(0xFFF0FDF4),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color: const Color(0xFFBBF7D0),
                                            width: 1)),
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Row(children: [
                                            Icon(
                                                Icons
                                                    .medical_information_outlined,
                                                color: Color(0xFF16A34A),
                                                size: 18),
                                            SizedBox(width: 8),
                                            Text('Diagnosis',
                                                style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFF16A34A)))
                                          ]),
                                          const SizedBox(height: 8),
                                          Text(prescription.diagnosis!,
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  color: Color(0xFF166534),
                                                  height: 1.5)),
                                        ]),
                                  ),
                                  const SizedBox(height: 20),
                                ],
                                if (prescription.medications != null &&
                                    prescription.medications!.isNotEmpty) ...[
                                  const Row(children: [
                                    Icon(Icons.medication_liquid_outlined,
                                        color: Color(0xFF7C3AED), size: 18),
                                    SizedBox(width: 8),
                                    Text('Medications',
                                        style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFF2D3748)))
                                  ]),
                                  const SizedBox(height: 12),
                                  ...prescription.medications!
                                      .map((medication) => Container(
                                            width: double.infinity,
                                            padding: const EdgeInsets.all(16),
                                            margin: const EdgeInsets.only(
                                                bottom: 12),
                                            decoration: BoxDecoration(
                                                color: const Color(0xFFFAF5FF),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                    color:
                                                        const Color(0xFFE9D5FF),
                                                    width: 1)),
                                            child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(medication.name,
                                                      style: const TextStyle(
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: Color(
                                                              0xFF2D3748))),
                                                  const SizedBox(height: 8),
                                                  if (medication.dosage != null)
                                                    _buildMedInfo('Dosage',
                                                        medication.dosage!),
                                                  if (medication.frequency !=
                                                      null)
                                                    _buildMedInfo('Frequency',
                                                        medication.frequency!),
                                                  if (medication.duration !=
                                                      null)
                                                    _buildMedInfo('Duration',
                                                        medication.duration!),
                                                ]),
                                          )),
                                  const SizedBox(height: 8),
                                ],
                                if (prescription.notes != null &&
                                    prescription.notes!.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                        color: const Color(0xFFFEF3C7),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color: const Color(0xFFFDE047),
                                            width: 1)),
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Row(children: [
                                            Icon(Icons.note_alt_outlined,
                                                color: Color(0xFFCA8A04),
                                                size: 18),
                                            SizedBox(width: 8),
                                            Text('Notes',
                                                style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.bold,
                                                    color: Color(0xFFCA8A04)))
                                          ]),
                                          const SizedBox(height: 8),
                                          Text(prescription.notes!,
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  color: Color(0xFF92400E),
                                                  height: 1.5)),
                                        ]),
                                  ),
                                ],
                                if (prescription.hasImage) ...[
                                  const SizedBox(height: 24),
                                  Center(
                                      child: Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                          colors: [
                                            widget.primaryColor,
                                            widget.primaryColor.withOpacity(0.8)
                                          ],
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight),
                                      borderRadius: BorderRadius.circular(15),
                                      boxShadow: [
                                        BoxShadow(
                                            color: widget.primaryColor
                                                .withOpacity(0.3),
                                            blurRadius: 8,
                                            offset: const Offset(0, 4))
                                      ],
                                    ),
                                    child: ElevatedButton.icon(
                                      icon: const Icon(Icons.image_outlined,
                                          size: 20),
                                      label: const Text(
                                          'View Prescription Image',
                                          style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 15)),
                                      onPressed: () =>
                                          _viewPrescriptionImage(prescription),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        foregroundColor: Colors.white,
                                        shadowColor: Colors.transparent,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 24, vertical: 14),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(15)),
                                        elevation: 0,
                                      ),
                                    ),
                                  )),
                                ],
                              ]),
                        )),
                  ],
                  // No data message (UI unchanged from your version)
                  if (vitals == null &&
                      labReports.isEmpty &&
                      prescriptions.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 40, horizontal: 20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 4))
                        ],
                      ),
                      child: Column(children: [
                        Icon(Icons.folder_open_outlined,
                            size: 64, color: Colors.grey[350]),
                        const SizedBox(height: 20),
                        Text('No Medical Data Available',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey[600])),
                        const SizedBox(height: 10),
                        Text(
                            'There is no recorded medical information for this particular visit.',
                            style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[500],
                                height: 1.4),
                            textAlign: TextAlign.center),
                      ]),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildMedInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
            width: 80,
            child: Text('$label:',
                style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500))),
        Expanded(
            child: Text(value,
                style:
                    const TextStyle(fontSize: 13, color: Color(0xFF4A5568)))),
      ]),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const SectionHeader({Key? key, required this.title, required this.icon})
      : super(key: key);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0, left: 4, top: 8),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: const Color(0xFF4A5568).withOpacity(0.08),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: const Color(0xFF4A5568), size: 20),
        ),
        const SizedBox(width: 12),
        Text(title,
            style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2D3748))),
      ]),
    );
  }
}

class VitalRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final Color? valueColor;
  const VitalRow(
      {Key? key,
      required this.icon,
      required this.iconColor,
      required this.title,
      required this.value,
      this.valueColor})
      : super(key: key);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 16),
        Expanded(
            child: Text(title,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2D3748)))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
              color: (valueColor ?? const Color(0xFF4A5568)).withOpacity(0.08),
              borderRadius: BorderRadius.circular(8)),
          child: Text(value,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? const Color(0xFF2D3748))),
        ),
      ]),
    );
  }
}
