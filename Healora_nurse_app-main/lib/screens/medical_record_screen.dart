import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:healora/models/patient.dart';
import 'package:healora/screens/add_visit_screen.dart';
import 'package:healora/utils/theme.dart';
import 'package:intl/intl.dart';
import 'package:healora/services/api_service.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:developer' as developer;
import 'package:healora/models/medical_record.dart';
import 'package:healora/models/prescription.dart';
import 'package:healora/models/lab_report.dart';
import 'package:healora/models/vitals.dart';
import 'package:flutter/foundation.dart';
import '../utils/network_image_with_auth.dart';
import 'medical_record_detail_screen.dart';
import '../utils/debug_utils.dart';

class MedicalRecordScreen extends StatefulWidget {
  final Patient patient;
  final bool isNewPatient;
  final MedicalRecord? currentVisit;
  final Function? toggleThemeMode;
  final ThemeMode? currentThemeMode;

  const MedicalRecordScreen({
    super.key,
    required this.patient,
    this.isNewPatient = false,
    this.currentVisit,
    this.toggleThemeMode,
    this.currentThemeMode,
  });

  @override
  State<MedicalRecordScreen> createState() => _MedicalRecordScreenState();
}

class _MedicalRecordScreenState extends State<MedicalRecordScreen> {
  late Patient _patient;
  late List<MedicalRecord> _medicalRecords = [];
  MedicalRecord? _currentVisit;
  bool _isLoading = false;
  String _errorMessage = '';
  bool _imageLoadError = false;
  bool _idProofLoadError = false;

  // Define color constants for a consistent theme
  final Color primaryColor = const Color.fromARGB(255, 12, 176, 104);
  final Color lightColor = const Color.fromARGB(255, 153, 255, 180);
  final Color darkColor = const Color.fromARGB(255, 0, 204, 109);
  Color backgroundColor = const Color.fromARGB(255, 240, 240, 240);
  Color cardBackground = Colors.white;
  Color textDark = const Color(0xFF212121);
  Color textMedium = const Color(0xFF757575);
  Color textLight = const Color(0xFFBDBDBD);
  Color borderColor = const Color(0xFFE0E0E0);

  @override
  void initState() {
    super.initState();
    _patient = widget.patient;

    // If a current visit was passed in, use it
    if (widget.currentVisit != null) {
      _currentVisit = widget.currentVisit;
    }

    _loadPatientData();

    if (widget.isNewPatient) {
      // If this is a new patient, automatically navigate to add visit
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _navigateToAddVisit();
        }
      });
    }
  }

  void _updateThemeColors() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    backgroundColor =
        isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5);
    cardBackground = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    textDark = isDark ? Colors.white : const Color(0xFF212121);
    textMedium = isDark ? Colors.grey.shade300 : const Color(0xFF757575);
    textLight = isDark ? Colors.grey.shade500 : const Color(0xFFBDBDBD);
    borderColor = isDark ? Colors.grey.shade700 : const Color(0xFFE0E0E0);
  }

  Future<void> _loadPatientData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });
    }

    try {
      developer.log('Loading patient data for ID: ${_patient.id}',
          name: 'MedicalRecordScreen');

      // First, get the patient details
      final patient = await ApiService.getPatientById(_patient.id);

      // Then, explicitly fetch medical records using the patient's displayId
      final medicalRecords =
          await ApiService.getMedicalRecords(patient.displayId);

      developer.log(
          'Fetched ${medicalRecords.length} medical records for patient ${patient.displayId}',
          name: 'MedicalRecordScreen');

      if (mounted) {
        setState(() {
          _patient = patient;
          _medicalRecords = medicalRecords;

          // Set current visit if available (most recent visit from today)
          final today = DateTime.now();
          final todayStart = DateTime(today.year, today.month, today.day);
          final todayEnd =
              todayStart.add(Duration(hours: 23, minutes: 59, seconds: 59));

          // Debug log to check date ranges
          developer.log('Today start: $todayStart, Today end: $todayEnd',
              name: 'MedicalRecordScreen');

          // Filter visits that occurred today
          final todayVisits = medicalRecords.where((record) {
            // Debug log each record's date for comparison
            developer.log(
                'Visit date: ${record.visitDate}, isToday: ${record.visitDate.isAfter(todayStart) && record.visitDate.isBefore(todayEnd)}',
                name: 'MedicalRecordScreen');

            return record.visitDate
                    .isAfter(todayStart.subtract(Duration(seconds: 1))) &&
                record.visitDate.isBefore(todayEnd.add(Duration(seconds: 1)));
          }).toList();

          developer.log('Found ${todayVisits.length} visits for today',
              name: 'MedicalRecordScreen');

          if (todayVisits.isNotEmpty) {
            // Sort by most recent first
            todayVisits.sort((a, b) => b.visitDate.compareTo(a.visitDate));
            _currentVisit = todayVisits.first;
            developer.log(
                'Set current visit: ${_currentVisit?.id} from ${_currentVisit?.visitDate}',
                name: 'MedicalRecordScreen');

            // Debug log the vitals to check if they exist
            if (_currentVisit?.vitals != null) {
              developer.log(
                  'Current visit has vitals: ${_currentVisit?.vitals?.heartRate}, ${_currentVisit?.vitals?.bloodPressure}',
                  name: 'MedicalRecordScreen');
            } else {
              developer.log('Current visit has NO vitals',
                  name: 'MedicalRecordScreen');
            }
          } else {
            _currentVisit = null;
            developer.log('No visits found for today',
                name: 'MedicalRecordScreen');
          }

          _isLoading = false;
          _imageLoadError = false;
          _idProofLoadError = false;
        });
      }
    } catch (e) {
      developer.log('Error loading patient data: $e',
          name: 'MedicalRecordScreen', error: e);
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load patient data: ${e.toString()}';
          _isLoading = false;
        });
      }
    }
  }

  void _navigateToAddVisit() {
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      try {
        final result = await Navigator.push<MedicalRecord>(
          context,
          MaterialPageRoute(
            builder: (context) => AddVisitScreen(
              patient: _patient,
              toggleThemeMode: widget.toggleThemeMode,
              currentThemeMode: widget.currentThemeMode,
            ),
          ),
        );

        if (result != null && mounted) {
          // Refresh the entire patient data to get updated visits
          await _loadPatientData();

          // Show success message
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 12),
                  Text('Visit added successfully'),
                ],
              ),
              backgroundColor: primaryColor,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          );
        }
      } catch (e) {
        developer.log('Error navigating to add visit: $e',
            name: 'MedicalRecordScreen');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error adding visit: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    });
  }

  void _viewFullImage(String url, String title) {
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      try {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Scaffold(
              appBar: AppBar(
                title: Text(title),
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              body: Center(
                child: InteractiveViewer(
                  panEnabled: true,
                  boundaryMargin: const EdgeInsets.all(20),
                  minScale: 0.5,
                  maxScale: 4,
                  child: Image(
                    image: NetworkImageWithAuth(url, useCache: false),
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                              : null,
                          color: primaryColor,
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline,
                                size: 48, color: Colors.red),
                            SizedBox(height: 16),
                            Text('Failed to load image'),
                            SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () {
                                if (Navigator.canPop(context)) {
                                  Navigator.pop(context);
                                }
                              },
                              child: Text('Close'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      } catch (e) {
        developer.log('Error viewing image: $e', name: 'MedicalRecordScreen');
      }
    });
  }

  void _viewBase64Image(String base64String, String title) {
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      try {
        // Remove any whitespace or line breaks
        final cleanedBase64 = base64String.replaceAll(RegExp(r'\s+'), '');

        // Check if the base64 string starts with data URI prefix and remove it if present
        String actualBase64 = cleanedBase64;
        if (cleanedBase64.startsWith('data:image')) {
          final commaIndex = cleanedBase64.indexOf(',');
          if (commaIndex != -1) {
            actualBase64 = cleanedBase64.substring(commaIndex + 1);
          }
        }

        final Uint8List bytes = base64Decode(actualBase64);

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => Scaffold(
              appBar: AppBar(
                title: Text(title),
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              body: Container(
                color: Colors.black,
                child: Center(
                  child: InteractiveViewer(
                    panEnabled: true,
                    boundaryMargin: const EdgeInsets.all(20),
                    minScale: 0.5,
                    maxScale: 4,
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.error_outline,
                                  size: 48, color: Colors.red),
                              const SizedBox(height: 16),
                              Text(
                                'Failed to display image',
                                style: TextStyle(color: Colors.white),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error displaying image: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    });
  }

  Widget _buildProfileImage() {
    if (_patient.photoUrl == null || _patient.photoUrl!.isEmpty) {
      return Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: primaryColor,
        ),
        child: Center(
          child: Text(
            _patient.name.isNotEmpty
                ? _patient.name.substring(0, 1).toUpperCase()
                : 'P',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 36,
            ),
          ),
        ),
      );
    }

    // Check if it's base64 data
    if (_patient.photoUrl!.startsWith('data:') ||
        !_patient.photoUrl!.startsWith('http')) {
      try {
        String base64String = _patient.photoUrl!;
        if (base64String.startsWith('data:image')) {
          final commaIndex = base64String.indexOf(',');
          if (commaIndex != -1) {
            base64String = base64String.substring(commaIndex + 1);
          }
        }

        final Uint8List bytes = base64Decode(base64String);
        return Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            image: DecorationImage(
              image: MemoryImage(bytes),
              fit: BoxFit.cover,
            ),
          ),
        );
      } catch (e) {
        return Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: primaryColor,
          ),
          child: Center(
            child: Text(
              _patient.name.isNotEmpty
                  ? _patient.name.substring(0, 1).toUpperCase()
                  : 'P',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 36,
              ),
            ),
          ),
        );
      }
    }

    // For URL-based images
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
      ),
      child: ClipOval(
        child: Image(
          image: NetworkImageWithAuth(_patient.photoUrl!, useCache: false),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: primaryColor,
              child: Center(
                child: Text(
                  _patient.name.isNotEmpty
                      ? _patient.name.substring(0, 1).toUpperCase()
                      : 'P',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 36,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildIdProofThumbnail() {
    if (_patient.idProof == null || _patient.idProof!.isEmpty) {
      return Container(
        height: 120,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.no_photography, color: Colors.grey, size: 48),
            SizedBox(height: 8),
            Text(
              "No ID Proof Available",
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    // Check if it's base64 data
    if (_patient.idProof!.startsWith('data:') ||
        !_patient.idProof!.startsWith('http')) {
      try {
        String base64String = _patient.idProof!;
        if (base64String.startsWith('data:image')) {
          final commaIndex = base64String.indexOf(',');
          if (commaIndex != -1) {
            base64String = base64String.substring(commaIndex + 1);
          }
        }

        final Uint8List bytes = base64Decode(base64String);
        return Container(
          height: 120,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey.shade100,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.broken_image, color: Colors.red, size: 48),
                      SizedBox(height: 8),
                      Text("Error Loading ID Proof",
                          style: TextStyle(fontSize: 12, color: Colors.red)),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      } catch (e) {
        return Container(
          height: 120,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, color: Colors.red, size: 48),
              SizedBox(height: 8),
              Text("Invalid ID Proof Data",
                  style: TextStyle(fontSize: 12, color: Colors.red)),
            ],
          ),
        );
      }
    }

    // For URL-based images
    return Container(
      height: 120,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image(
          image: NetworkImageWithAuth(_patient.idProof!, useCache: false),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              color: Colors.grey.shade100,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.broken_image, color: Colors.red, size: 48),
                  SizedBox(height: 8),
                  Text("Error Loading ID Proof",
                      style: TextStyle(fontSize: 12, color: Colors.red)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _viewIdProof() {
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (_patient.idProof == null || _patient.idProof!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.info, color: Colors.white),
                SizedBox(width: 12),
                Text('No ID proof available'),
              ],
            ),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      // Check if it's base64 data
      if (_patient.idProof!.startsWith('data:') ||
          !_patient.idProof!.startsWith('http')) {
        _viewBase64Image(_patient.idProof!, 'ID Proof');
      } else {
        _viewFullImage(_patient.idProof!, 'ID Proof');
      }
    });
  }

  void _navigateToMedicalRecordDetail(MedicalRecord record) {
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      try {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MedicalRecordDetailScreen(
              patient: _patient,
              medicalRecord: record,
              primaryColor: primaryColor,
            ),
          ),
        );
      } catch (e) {
        developer.log('Error navigating to medical record detail: $e',
            name: 'MedicalRecordScreen');
      }
    });
  }

  String _calculateBMI(double? height, double? weight) {
    if (height == null || weight == null || height <= 0 || weight <= 0)
      return 'N/A';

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

  @override
  Widget build(BuildContext context) {
    _updateThemeColors();

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Medical Record'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Container(
            margin: EdgeInsets.only(right: 16),
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'ID: ${_patient.displayId}',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : _errorMessage.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: EdgeInsets.all(20),
                        margin: EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: cardBackground,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            )
                          ],
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.error_outline,
                                size: 48, color: Colors.red),
                            SizedBox(height: 16),
                            Text(
                              _errorMessage,
                              style: TextStyle(color: Colors.red),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 24),
                            ElevatedButton.icon(
                              onPressed: _loadPatientData,
                              icon: Icon(Icons.refresh),
                              label: Text('Retry'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadPatientData,
                  color: primaryColor,
                  child: SingleChildScrollView(
                    physics: AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Patient Information Card
                        Container(
                          margin: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cardBackground,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Patient Header
                                Row(
                                  children: [
                                    GestureDetector(
                                      onTap: _patient.photoUrl != null &&
                                              _patient.photoUrl!.isNotEmpty
                                          ? () {
                                              if (!mounted) return;

                                              WidgetsBinding.instance
                                                  .addPostFrameCallback((_) {
                                                if (!mounted) return;

                                                if (_patient.photoUrl!
                                                        .startsWith('data:') ||
                                                    !_patient.photoUrl!
                                                        .startsWith('http')) {
                                                  _viewBase64Image(
                                                      _patient.photoUrl!,
                                                      'Profile Photo');
                                                } else {
                                                  _viewFullImage(
                                                      _patient.photoUrl!,
                                                      'Profile Photo');
                                                }
                                              });
                                            }
                                          : null,
                                      child: _buildProfileImage(),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _patient.name,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 24,
                                              color: textDark,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Icon(
                                                _patient.gender == 'Male'
                                                    ? Icons.male
                                                    : Icons.female,
                                                size: 18,
                                                color: textMedium,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${_patient.age} years • ${_patient.gender}',
                                                style: TextStyle(
                                                  color: textMedium,
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Icon(Icons.phone,
                                                  size: 18, color: textMedium),
                                              const SizedBox(width: 4),
                                              Text(
                                                _patient.phoneNumber,
                                                style: TextStyle(
                                                  color: textMedium,
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (_patient.bloodGroup != null &&
                                              _patient
                                                  .bloodGroup!.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Icon(Icons.bloodtype,
                                                    size: 18,
                                                    color: Colors.red),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Blood Group: ${_patient.bloodGroup}',
                                                  style: TextStyle(
                                                    color: Colors.red,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 16,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 16),
                                Divider(color: borderColor),
                                const SizedBox(height: 16),

                                // Address
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(Icons.home_outlined,
                                        size: 20, color: primaryColor),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Address',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                              color: textDark,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            _patient.address,
                                            style: TextStyle(
                                              color: textMedium,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                // Emergency Contact
                                if (_patient.emergencyContact != null &&
                                    _patient.emergencyContact!.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.emergency_outlined,
                                          size: 20, color: primaryColor),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Emergency Contact',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                color: textDark,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _patient.emergencyContact!,
                                              style: TextStyle(
                                                color: textMedium,
                                                fontSize: 16,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],

                                const SizedBox(height: 16),
                                Divider(color: borderColor),
                                const SizedBox(height: 16),

                                // ID Proof Document
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.badge_outlined,
                                            size: 20, color: primaryColor),
                                        SizedBox(width: 8),
                                        Text(
                                          'ID Proof Document',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: textDark,
                                          ),
                                        ),
                                      ],
                                    ),
                                    ElevatedButton(
                                      onPressed: _viewIdProof,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: primaryColor,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16, vertical: 8),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.visibility, size: 16),
                                          SizedBox(width: 4),
                                          Text('View'),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 12),

                                // ID Proof Thumbnail
                                GestureDetector(
                                  onTap: _viewIdProof,
                                  child: _buildIdProofThumbnail(),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Current Visit Section (if available)
                        if (_currentVisit != null) ...[
                          Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(Icons.today, color: primaryColor),
                                    SizedBox(width: 8),
                                    Text(
                                      'Current Visit (Today)',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: textDark,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: primaryColor,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    'TODAY',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Current Visit Time
                          Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 4),
                            child: Row(
                              children: [
                                Icon(Icons.access_time,
                                    size: 16, color: textMedium),
                                SizedBox(width: 8),
                                Text(
                                  _formatVisitTime(_currentVisit!.visitDate),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: textMedium,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Current Visit Vitals
                          if (_currentVisit!.vitals != null)
                            Container(
                              margin: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: cardBackground,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: primaryColor.withOpacity(0.3)),
                                boxShadow: [
                                  BoxShadow(
                                    color: primaryColor.withOpacity(0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Vital Signs',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    _buildVitalsGrid(_currentVisit!.vitals!),

                                    // Symptoms
                                    if (_currentVisit!.vitals != null &&
                                        _currentVisit!.vitals!.symptoms !=
                                            null &&
                                        _currentVisit!
                                            .vitals!.symptoms!.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: Colors.orange.withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                              color: Colors.orange
                                                  .withOpacity(0.3)),
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Icon(Icons.sick,
                                                size: 16, color: Colors.orange),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Symptoms',
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 14,
                                                      color: Colors.orange,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    _currentVisit!
                                                        .vitals!.symptoms!,
                                                    style: TextStyle(
                                                      color: textDark,
                                                      fontSize: 14,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                        ],

                        // Medical History Section
                        Container(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.history, color: primaryColor),
                                  SizedBox(width: 8),
                                  Text(
                                    'Medical History',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: textDark,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: lightColor.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  '${_medicalRecords.length} visits',
                                  style: TextStyle(
                                    color: primaryColor,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Medical History List
                        _medicalRecords.isEmpty
                            ? Center(
                                child: Container(
                                  margin: EdgeInsets.all(32),
                                  padding: EdgeInsets.all(24),
                                  decoration: BoxDecoration(
                                    color: cardBackground,
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 8,
                                        offset: Offset(0, 2),
                                      )
                                    ],
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.timeline,
                                        size: 48,
                                        color: textLight,
                                      ),
                                      SizedBox(height: 16),
                                      Text(
                                        'No medical records yet',
                                        style: TextStyle(
                                          color: textMedium,
                                          fontSize: 16,
                                        ),
                                      ),
                                      SizedBox(height: 8),
                                      Text(
                                        'Add a new visit to start recording the patient\'s medical history',
                                        style: TextStyle(
                                          color: textLight,
                                          fontSize: 14,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _medicalRecords.length,
                                itemBuilder: (context, index) {
                                  // Skip the current visit in the history list if it's already displayed above
                                  if (_currentVisit != null &&
                                      _currentVisit!.id ==
                                          _medicalRecords[index].id) {
                                    return const SizedBox.shrink();
                                  }
                                  return _buildMedicalRecordCard(
                                      _medicalRecords[index]);
                                },
                              ),

                        // Add some extra padding at the bottom
                        SizedBox(height: 80),
                      ],
                    ),
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToAddVisit,
        backgroundColor: primaryColor,
        icon: const Icon(Icons.add),
        label: const Text('New Visit'),
        tooltip: 'Add New Visit',
      ),
    );
  }

  Widget _buildVitalsGrid(Vitals vitals) {
    return Column(
      children: [
        // First row - Heart Rate and Blood Pressure
        Row(
          children: [
            if (vitals.heartRate != null)
              Expanded(
                child: _buildVitalCard(
                  'Heart Rate',
                  '${vitals.heartRate} bpm',
                  Icons.favorite,
                  Colors.red,
                ),
              ),
            if (vitals.heartRate != null && vitals.bloodPressure != null)
              const SizedBox(width: 8),
            if (vitals.bloodPressure != null)
              Expanded(
                child: _buildVitalCard(
                  'Blood Pressure',
                  vitals.bloodPressure!,
                  Icons.monitor_heart,
                  Colors.blue,
                ),
              ),
          ],
        ),

        const SizedBox(height: 8),

        // Second row - Temperature and Weight
        Row(
          children: [
            if (vitals.temperature != null)
              Expanded(
                child: _buildVitalCard(
                  'Temperature',
                  '${vitals.temperature}°C',
                  Icons.thermostat,
                  Colors.orange,
                ),
              ),
            if (vitals.temperature != null && vitals.weight != null)
              const SizedBox(width: 8),
            if (vitals.weight != null)
              Expanded(
                child: _buildVitalCard(
                  'Weight',
                  '${vitals.weight} kg',
                  Icons.scale,
                  Colors.green,
                ),
              ),
          ],
        ),

        const SizedBox(height: 8),

        // Third row - Height and BMI
        Row(
          children: [
            if (vitals.height != null)
              Expanded(
                child: _buildVitalCard(
                  'Height',
                  '${vitals.height} cm',
                  Icons.height,
                  Colors.purple,
                ),
              ),
            if (vitals.height != null && vitals.weight != null)
              const SizedBox(width: 8),
            if (vitals.height != null && vitals.weight != null)
              Expanded(
                child: _buildVitalCard(
                  'BMI',
                  _calculateBMI(vitals.height, vitals.weight),
                  Icons.calculate,
                  Colors.teal,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildVitalCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              color: textDark,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicalRecordCard(MedicalRecord record) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: cardBackground,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, MMMM d, yyyy').format(record.visitDate),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: textDark,
                      ),
                    ),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 14, color: textMedium),
                        SizedBox(width: 4),
                        Text(
                          _formatVisitTime(record.visitDate),
                          style: TextStyle(
                            fontSize: 14,
                            color: textMedium,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                ElevatedButton(
                  onPressed: () => _navigateToMedicalRecordDetail(record),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.visibility, size: 16),
                      SizedBox(width: 4),
                      Text('View'),
                    ],
                  ),
                ),
              ],
            ),

            // Quick summary
            if (record.vitals != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Icon(Icons.monitor_heart, size: 16, color: primaryColor),
                    const SizedBox(width: 8),
                    Text(
                      'Vitals recorded',
                      style: TextStyle(
                        fontSize: 12,
                        color: textMedium,
                      ),
                    ),
                    if (record.vitals != null &&
                        record.vitals!.symptoms != null &&
                        record.vitals!.symptoms!.isNotEmpty) ...[
                      const SizedBox(width: 16),
                      Icon(Icons.sick, size: 16, color: Colors.orange),
                      const SizedBox(width: 4),
                      Text(
                        'Symptoms noted',
                        style: TextStyle(
                          fontSize: 12,
                          color: textMedium,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatVisitTime(DateTime visitDate) {
    try {
      // Check if we have actual time data
      if (visitDate.hour == 0 &&
          visitDate.minute == 0 &&
          visitDate.second == 0) {
        return 'Time not specified';
      }

      // Format the time properly with seconds
      return DateFormat('h:mm:ss a').format(visitDate);
    } catch (e) {
      developer.log('Error formatting visit time: $e',
          name: 'MedicalRecordScreen');
      return 'Time unavailable';
    }
  }

  void _refreshCurrentVisit() async {
    try {
      // Reload patient data to get the latest visits
      await _loadPatientData();

      if (mounted) {
        setState(() {
          // The _loadPatientData() method will automatically set _currentVisit
        });
      }
    } catch (e) {
      developer.log('Error refreshing current visit: $e',
          name: 'MedicalRecordScreen');
    }
  }
}
