import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:healora/models/lab_report.dart';
import 'package:healora/models/medical_record.dart';
import 'package:healora/models/patient.dart';
import 'package:healora/models/vitals.dart';
import 'package:healora/services/api_service.dart';
import 'package:healora/utils/theme.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:healora/utils/image_picker_utils.dart';
import 'package:path/path.dart' as path;

class AddVisitScreen extends StatefulWidget {
  final Patient patient;
  final MedicalRecord? currentVisit;
  final Function? toggleThemeMode;
  final ThemeMode? currentThemeMode;

  const AddVisitScreen({
    super.key,
    required this.patient,
    this.currentVisit,
    this.toggleThemeMode,
    this.currentThemeMode,
  });

  @override
  State<AddVisitScreen> createState() => _AddVisitScreenState();
}

class _AddVisitScreenState extends State<AddVisitScreen> {
  final _formKey = GlobalKey<FormState>();

  // Form fields
  late DateTime _visitDate;
  String? _symptoms;

  // Vitals
  double? _temperature;
  double? _height;
  double? _weight;
  String? _bloodPressure;
  int? _heartRate;

  List<LabReport> _labReports = [];

  bool _isLoading = false;
  bool _isLabReportLoading = false;
  String _errorMessage = '';
  TextEditingController _temperatureController = TextEditingController();
  TextEditingController _heightController = TextEditingController();
  TextEditingController _weightController = TextEditingController();
  TextEditingController _bloodPressureController = TextEditingController();
  TextEditingController _heartRateController = TextEditingController();
  TextEditingController _symptomsController = TextEditingController();

  // Image picker
  final ImagePicker _picker = ImagePicker();

  // Pink theme colors based on RGB(255, 12, 176, 104)
  final Color primaryColor = const Color.fromARGB(255, 12, 176, 104);
  final Color lightColor = const Color.fromARGB(255, 153, 255, 180);
  final Color darkColor = const Color.fromARGB(255, 0, 204, 109);
  final Color backgroundColor = const Color.fromARGB(255, 255, 240, 250);

  @override
  void initState() {
    super.initState();
    _visitDate = DateTime.now();

    if (widget.currentVisit != null) {
      _populateFormFromVisit(widget.currentVisit!);
    }
  }

  void _populateFormFromVisit(MedicalRecord visit) {
    _visitDate = visit.visitDate;
    _symptoms = visit.symptoms;
    _symptomsController.text = visit.symptoms ?? '';

    if (visit.vitals != null) {
      _temperature = visit.vitals!.temperature;
      _height = visit.vitals!.height;
      _weight = visit.vitals!.weight;
      _bloodPressure = visit.vitals!.bloodPressure;
      _heartRate = visit.vitals!.heartRate;

      _temperatureController.text = _temperature?.toString() ?? '';
      _heightController.text = _height?.toString() ?? '';
      _weightController.text = _weight?.toString() ?? '';
      _bloodPressureController.text = _bloodPressure ?? '';
      _heartRateController.text = _heartRate?.toString() ?? '';
    }

    _labReports = visit.labReports ?? [];
  }

  // Show the photo selection dialog - Updated to only show camera and gallery options
  Future<void> _showLabReportSourceDialog() async {
    await showDialog(
      context: context,
      builder: (BuildContext context) {
        final isDarkMode = Theme.of(context).brightness == Brightness.dark;
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.0),
          ),
          backgroundColor: isDarkMode ? Colors.grey[850] : Colors.white,
          child: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Select Lab Report',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDarkMode ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.camera_alt, color: primaryColor),
                  ),
                  title: Text(
                    'Take a photo',
                    style: TextStyle(
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickLabReportFromCamera();
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.photo_library, color: primaryColor),
                  ),
                  title: Text(
                    'Choose from gallery',
                    style: TextStyle(
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _pickLabReportFromGallery();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Pick lab report from camera
  Future<void> _pickLabReportFromCamera() async {
    try {
      setState(() {
        _isLabReportLoading = true;
      });

      final file = await ImagePickerUtils.openCamera(
        context: context,
        imageQuality: 80,
      );

      if (file != null) {
        final fileName = path.basename(file.path);
        final bytes = await file.readAsBytes();
        final base64Data = base64Encode(bytes);

        developer.log(
            'Lab report from camera encoded as base64 (${base64Data.length} chars)',
            name: 'AddVisitScreen');

        setState(() {
          _labReports.add(LabReport(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            name: fileName,
            date: DateTime.now(),
            reportData: base64Data,
            reportType: 'jpg',
            patientId: widget.patient.displayId,
            visitId: '0', // Will be assigned when visit is created
          ));
          _isLabReportLoading = false;
        });
      } else {
        setState(() {
          _isLabReportLoading = false;
        });
      }
    } catch (e) {
      developer.log('Error picking lab report from camera: $e',
          name: 'AddVisitScreen', error: e);
      setState(() {
        _isLabReportLoading = false;
      });
    }
  }

  // Pick lab report from gallery
  Future<void> _pickLabReportFromGallery() async {
    try {
      setState(() {
        _isLabReportLoading = true;
      });

      final file = await ImagePickerUtils.openGallery(
        context: context,
        imageQuality: 80,
      );

      if (file != null) {
        final fileName = path.basename(file.path);
        final bytes = await file.readAsBytes();
        final base64Data = base64Encode(bytes);

        developer.log(
            'Lab report from gallery encoded as base64 (${base64Data.length} chars)',
            name: 'AddVisitScreen');

        setState(() {
          _labReports.add(LabReport(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            name: fileName,
            date: DateTime.now(),
            reportData: base64Data,
            reportType: fileName.split('.').last,
            patientId: widget.patient.displayId,
            visitId: '0', // Will be assigned when visit is created
          ));
          _isLabReportLoading = false;
        });
      } else {
        setState(() {
          _isLabReportLoading = false;
        });
      }
    } catch (e) {
      developer.log('Error picking lab report from gallery: $e',
          name: 'AddVisitScreen', error: e);
      setState(() {
        _isLabReportLoading = false;
      });
    }
  }

  // Update the _saveVisit method to handle the new schema
  Future<void> _saveVisit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    _formKey.currentState!.save();

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Format date and time for the backend
      final visitDate = DateFormat('yyyy-MM-dd').format(_visitDate);
      final visitTime = DateFormat('HH:mm:ss').format(_visitDate);

      // Create request data
      final Map<String, dynamic> requestData = {
        'patient_id': widget.patient.displayId,
        'visit_date': visitDate,
        'visit_time': visitTime,
        'vitals': {
          'heart_rate': _heartRate ?? 0,
          'blood_pressure': _bloodPressure ?? '0/0',
          'temperature': _temperature ?? 0.0,
          'weight': _weight ?? 0.0,
          'height': _height ?? 0.0,
          'symptoms': _symptoms ?? 'No symptoms recorded',
        },
      };

      // Handle lab reports
      if (_labReports.isNotEmpty) {
        List<Map<String, dynamic>> labReportList = [];
        for (var report in _labReports) {
          labReportList.add({
            'name': report.name,
            'base64': report.reportData,
            'type': report.reportType,
          });
        }
        requestData['lab_reports'] = labReportList;
      }

      // Call API to create visit
      final visitResponse = await ApiService.createVisit(requestData);
      final newVisit = MedicalRecord.fromJson(visitResponse);

      if (mounted) {
        // Use a post-frame callback to ensure navigation happens after the current frame
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.pop(context, newVisit);
          }
        });
      }
    } catch (e) {
      developer.log('Error saving visit: $e', name: 'AddVisitScreen', error: e);
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to save visit: ${e.toString()}';
        });

        // Use post-frame callback for showing snackbar too
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(_errorMessage)),
            );
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Get status for vital signs
  String _getVitalStatus(String type, String value) {
    if (value.isEmpty) return '';

    switch (type) {
      case 'temperature':
        double? temp = double.tryParse(value);
        if (temp == null) return '';
        if (temp < 36.1) return 'Low';
        if (temp > 37.8) return 'High';
        return 'Normal';

      case 'heartRate':
        int? rate = int.tryParse(value);
        if (rate == null) return '';
        if (rate < 60) return 'Low';
        if (rate > 100) return 'High';
        return 'Normal';

      case 'bloodPressure':
        if (value.isEmpty) return '';

        List<String> parts = value.split('/');
        if (parts.length != 2) return '';

        int? systolic = int.tryParse(parts[0].trim());
        int? diastolic = int.tryParse(parts[1].trim());

        if (systolic == null || diastolic == null) return '';

        if (systolic < 90 || diastolic < 60) return 'Low';
        if (systolic >= 140 || diastolic >= 90) return 'High';
        return 'Normal';

      default:
        return '';
    }
  }

  // Get color for vital status
  Color _getVitalStatusColor(String status) {
    switch (status) {
      case 'Low':
        return Colors.orange;
      case 'High':
        return Colors.red;
      case 'Normal':
        return Colors.green;
      default:
        return Colors.black;
    }
  }

  // Calculate BMI from height and weight
  String _calculateBMI() {
    if (_heightController.text.isEmpty || _weightController.text.isEmpty) {
      return '';
    }

    double? height = double.tryParse(_heightController.text);
    double? weight = double.tryParse(_weightController.text);

    if (height == null || weight == null || height <= 0 || weight <= 0) {
      return '';
    }

    // Convert height from cm to m
    final heightInMeters = height / 100;
    final bmi = weight / (heightInMeters * heightInMeters);

    String status = '';
    if (bmi < 18.5) {
      status = ' (Underweight)';
    } else if (bmi < 25) {
      status = ' (Normal)';
    } else if (bmi < 30) {
      status = ' (Overweight)';
    } else {
      status = ' (Obese)';
    }

    return '${bmi.toStringAsFixed(1)}$status';
  }

  // Get color for BMI status
  Color _getBmiStatusColor() {
    if (_heightController.text.isEmpty || _weightController.text.isEmpty) {
      return Colors.black;
    }

    double? height = double.tryParse(_heightController.text);
    double? weight = double.tryParse(_weightController.text);

    if (height == null || weight == null || height <= 0 || weight <= 0) {
      return Colors.black;
    }

    final heightInMeters = height / 100;
    final bmi = weight / (heightInMeters * heightInMeters);

    if (bmi < 18.5) {
      return Colors.orange;
    } else if (bmi < 25) {
      return Colors.green;
    } else if (bmi < 30) {
      return Colors.orange;
    } else {
      return Colors.red;
    }
  }

  // Fix for the _buildVitalField method to remove the duplicate unit parameter
  Widget _buildVitalField({
    required String label,
    required TextEditingController controller,
    required Function(String) onChanged,
    required IconData icon,
    String? unit,
    TextInputType keyboardType = TextInputType.number,
    String? vitalType,
  }) {
    // Get status if vitalType is provided
    String status = '';
    if (vitalType != null && controller.text.isNotEmpty) {
      status = _getVitalStatus(vitalType, controller.text);
    }

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDarkMode ? Colors.grey[800] : backgroundColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDarkMode ? 0.3 : 0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(icon, color: isDarkMode ? lightColor : darkColor, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: TextFormField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: label,
                  border: InputBorder.none,
                  suffixText: status.isNotEmpty ? '$unit • $status' : unit,
                  suffixStyle: TextStyle(
                    color:
                        status.isNotEmpty ? _getVitalStatusColor(status) : null,
                    fontWeight: status.isNotEmpty ? FontWeight.bold : null,
                  ),
                  labelStyle: TextStyle(
                      color: isDarkMode ? Colors.grey[300] : darkColor),
                ),
                keyboardType: keyboardType,
                onChanged: (value) {
                  onChanged(value);
                  // Trigger rebuild to update status
                  setState(() {});
                },
                style: TextStyle(
                  fontSize: 16,
                  color: isDarkMode ? Colors.white : Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDarkMode ? Colors.white : Colors.black87;
    final cardColor = isDarkMode ? Colors.grey[850] : Colors.white;
    final backgroundColor = isDarkMode
        ? Colors.grey[900]
        : const Color.fromARGB(255, 255, 240, 250);
    final borderColor = isDarkMode ? Colors.grey[700] : Colors.grey.shade300;
    final textMedium = isDarkMode ? Colors.grey[400] : Colors.grey[600];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.currentVisit == null ? 'Add Visit' : 'Edit Visit'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
              ),
            )
          : Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDarkMode
                      ? [
                          Colors.grey[900]!,
                          Colors.grey[850]!,
                        ]
                      : [
                          const Color.fromARGB(255, 255, 240, 250),
                          Colors.white,
                        ],
                ),
              ),
              // Form should be wrapped in a SingleChildScrollView
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Patient info
                      Card(
                        elevation: 4,
                        color: cardColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: lightColor,
                                radius: 30,
                                child: Icon(
                                  Icons.person,
                                  color: darkColor,
                                  size: 36,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            widget.patient.name,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${widget.patient.age} years, ${widget.patient.gender}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      widget.patient.phoneNumber,
                                      style: const TextStyle(
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'ID: ${widget.patient.displayId}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Visit Date and Time - Now fixed and non-changeable
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              spreadRadius: 1,
                              blurRadius: 3,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Visit Information',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12, horizontal: 16),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: borderColor!),
                                      borderRadius: BorderRadius.circular(8),
                                      color: isDarkMode
                                          ? Colors.grey[800]
                                          : Colors.white,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.calendar_today,
                                            color: primaryColor),
                                        const SizedBox(width: 8),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Date',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: textMedium,
                                              ),
                                            ),
                                            Text(
                                              DateFormat('MMM d, y')
                                                  .format(_visitDate),
                                              style: TextStyle(
                                                fontSize: 16,
                                                color: textColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12, horizontal: 16),
                                    decoration: BoxDecoration(
                                      border: Border.all(color: borderColor!),
                                      borderRadius: BorderRadius.circular(8),
                                      color: isDarkMode
                                          ? Colors.grey[800]
                                          : Colors.white,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.access_time,
                                            color: primaryColor),
                                        const SizedBox(width: 8),
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Time',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: textMedium,
                                              ),
                                            ),
                                            Text(
                                              DateFormat('h:mm a')
                                                  .format(_visitDate),
                                              style: TextStyle(
                                                fontSize: 16,
                                                color: textColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            // Symptoms
                            TextFormField(
                              controller: _symptomsController,
                              decoration: InputDecoration(
                                labelText: 'Symptoms',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: borderColor!),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: borderColor!),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: primaryColor),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                    vertical: 15, horizontal: 15),
                                filled: true,
                                fillColor: isDarkMode
                                    ? Colors.grey[800]
                                    : Colors.grey.shade50,
                              ),
                              maxLines: 3,
                              style: TextStyle(color: textColor),
                              onChanged: (value) => _symptoms = value,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Vitals Section
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              spreadRadius: 1,
                              blurRadius: 3,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.favorite, color: primaryColor),
                                const SizedBox(width: 8),
                                Text(
                                  'Vitals',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),

                            _buildVitalField(
                              label: 'Temperature',
                              controller: _temperatureController,
                              onChanged: (value) {
                                _temperature = value.isEmpty
                                    ? null
                                    : double.tryParse(value);
                              },
                              icon: Icons.thermostat,
                              unit: '°C',
                              vitalType: 'temperature',
                            ),

                            _buildVitalField(
                              label: 'Heart Rate',
                              controller: _heartRateController,
                              onChanged: (value) {
                                _heartRate =
                                    value.isEmpty ? null : int.tryParse(value);
                              },
                              icon: Icons.favorite,
                              unit: 'bpm',
                              vitalType: 'heartRate',
                            ),

                            _buildVitalField(
                              label: 'Blood Pressure',
                              controller: _bloodPressureController,
                              onChanged: (value) {
                                _bloodPressure = value.isEmpty ? null : value;
                              },
                              icon: Icons.speed,
                              keyboardType: TextInputType.text,
                              unit: 'mmHg',
                            ),

                            _buildVitalField(
                              label: 'Height',
                              controller: _heightController,
                              onChanged: (value) {
                                _height = value.isEmpty
                                    ? null
                                    : double.tryParse(value);
                                // Trigger rebuild to update BMI
                                setState(() {});
                              },
                              icon: Icons.height,
                              unit: 'cm',
                            ),

                            _buildVitalField(
                              label: 'Weight',
                              controller: _weightController,
                              onChanged: (value) {
                                _weight = value.isEmpty
                                    ? null
                                    : double.tryParse(value);
                                // Trigger rebuild to update BMI
                                setState(() {});
                              },
                              icon: Icons.monitor_weight,
                              unit: 'kg',
                            ),

                            // BMI Display (if height and weight are available)
                            if (_calculateBMI().isNotEmpty)
                              Container(
                                margin: const EdgeInsets.only(top: 8),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: isDarkMode
                                      ? Colors.grey[800]
                                      : Colors.grey.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: borderColor!),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.monitor_weight,
                                        color: _getBmiStatusColor(), size: 28),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'BMI (Body Mass Index)',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: textColor,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            _calculateBMI(),
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: _getBmiStatusColor(),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Lab Reports Section
                      Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              spreadRadius: 1,
                              blurRadius: 3,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.description,
                                        color: primaryColor),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Lab Reports',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: textColor,
                                      ),
                                    ),
                                  ],
                                ),
                                ElevatedButton.icon(
                                  onPressed: _isLabReportLoading
                                      ? null
                                      : _showLabReportSourceDialog,
                                  icon: _isLabReportLoading
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.add),
                                  label: const Text('Add'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryColor,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            if (_labReports.isEmpty)
                              Center(
                                child: Text(
                                  'No lab reports added yet',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: textMedium,
                                  ),
                                ),
                              )
                            else
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _labReports.length,
                                itemBuilder: (context, index) {
                                  final report = _labReports[index];
                                  return ListTile(
                                    leading: const Icon(Icons.description),
                                    title: Text(
                                      report.name,
                                      style: TextStyle(color: textColor),
                                    ),
                                    subtitle: Text(
                                      DateFormat('MMM d, yyyy')
                                          .format(report.date),
                                      style: TextStyle(color: textMedium),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.red),
                                      onPressed: () {
                                        setState(() {
                                          _labReports.removeAt(index);
                                        });
                                      },
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      if (_errorMessage.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border:
                                Border.all(color: Colors.red.withOpacity(0.5)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline,
                                  color: Colors.red),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _errorMessage,
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ),

                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _saveVisit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Save Visit',
                                  style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
