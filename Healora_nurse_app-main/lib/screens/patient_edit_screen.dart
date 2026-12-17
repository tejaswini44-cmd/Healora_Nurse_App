import 'package:flutter/material.dart';
import 'package:healora/models/patient.dart';
import 'package:healora/services/api_service.dart';
import 'package:healora/utils/theme.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'dart:developer' as developer;
import 'package:healora/utils/image_picker_utils.dart';

class PatientEditScreen extends StatefulWidget {
  final Patient patient;
  final Function toggleThemeMode;
  final ThemeMode currentThemeMode;

  const PatientEditScreen({
    super.key,
    required this.patient,
    required this.toggleThemeMode,
    required this.currentThemeMode,
  });

  @override
  State<PatientEditScreen> createState() => _PatientEditScreenState();
}

class _PatientEditScreenState extends State<PatientEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _ageController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _emergencyContactController;
  late final TextEditingController _bloodGroupController;

  late String _gender;
  File? _profileImage;
  File? _idProofImage;
  bool _isLoading = false;
  String? _profileImageUrl;
  String? _idProofImageUrl;
  final _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.patient.name);
    _ageController = TextEditingController(text: widget.patient.age.toString());
    _phoneController = TextEditingController(text: widget.patient.phoneNumber);
    _addressController = TextEditingController(text: widget.patient.address);
    _emergencyContactController =
        TextEditingController(text: widget.patient.emergencyContact ?? '');
    _bloodGroupController =
        TextEditingController(text: widget.patient.bloodGroup ?? '');
    _gender = widget.patient.gender;

    // Store the URLs for existing images
    _profileImageUrl = widget.patient.photoUrl != null
        ? _getFullImageUrl(widget.patient.photoUrl)
        : null;
    _idProofImageUrl = widget.patient.idProof != null
        ? _getFullImageUrl(widget.patient.idProof)
        : null;

    developer.log(
        'Initialized edit screen with patient: ${widget.patient.name}',
        name: 'PatientEditScreen');
    developer.log('Photo URL: ${widget.patient.photoUrl}',
        name: 'PatientEditScreen');
  }

  String _getFullImageUrl(String? url) {
    if (url == null || url.isEmpty) {
      return '';
    }

    // If the URL already starts with http, return it as is
    if (url.startsWith('http')) {
      return url;
    }

    // Otherwise, prepend the base URL
    const String baseUrl = 'http://127.0.0.1:5000';
    if (url.startsWith('/')) {
      return baseUrl + url;
    } else {
      return '$baseUrl/$url';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _emergencyContactController.dispose();
    _bloodGroupController.dispose();
    super.dispose();
  }

  void _showImageSourceDialog(bool isProfile) {
    ImagePickerUtils.showImageSourceDialog(
      context: context,
      title: isProfile ? 'Update Profile Photo' : 'Update ID Proof',
    ).then((file) {
      if (file != null) {
        setState(() {
          if (isProfile) {
            _profileImage = file;
            _profileImageUrl = null; // Clear the URL since we have a new file
          } else {
            _idProofImage = file;
            _idProofImageUrl = null; // Clear the URL since we have a new file
          }
        });
      }
    });
  }

  void _updatePatient() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Prepare patient data for update
        final patientData = {
          'name': _nameController.text,
          'age': int.tryParse(_ageController.text) ?? 0,
          'gender': _gender,
          'phoneNumber': _phoneController.text,
          'address': _addressController.text,
          'emergencyContact': _emergencyContactController.text.isNotEmpty
              ? _emergencyContactController.text
              : null,
          'bloodGroup': _bloodGroupController.text.isNotEmpty
              ? _bloodGroupController.text
              : null,
        };

        // Handle profile image
        if (_profileImage != null) {
          patientData['photoUrl'] = _profileImage;
        } else if (_profileImageUrl != null) {
          // Keep existing URL
          patientData['photoUrl'] = _profileImageUrl;
        }

        // Handle ID proof image
        if (_idProofImage != null) {
          patientData['idProof'] = _idProofImage;
        } else if (_idProofImageUrl != null) {
          // Keep existing URL
          patientData['idProof'] = _idProofImageUrl;
        }

        developer.log('Updating patient with data: $patientData',
            name: 'PatientEditScreen');

        // Call API to update patient
        final updatedPatient = await ApiService.updatePatient(
          widget.patient.id,
          patientData,
        );

        developer.log('Patient updated successfully: ${updatedPatient.name}',
            name: 'PatientEditScreen');
        developer.log('Updated photo URL: ${updatedPatient.photoUrl}',
            name: 'PatientEditScreen');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Patient information updated successfully!'),
              backgroundColor: AppTheme.primaryColor,
            ),
          );

          // Return the updated patient to the previous screen
          Navigator.pop(context, updatedPatient);
        }
      } catch (e) {
        developer.log('Error updating patient: $e',
            name: 'PatientEditScreen', error: e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error updating patient: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Patient'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Add dark mode toggle in the app bar
          IconButton(
            icon: Icon(
              widget.currentThemeMode == ThemeMode.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
              color: Colors.white,
            ),
            onPressed: () {
              widget.toggleThemeMode();
            },
            tooltip: widget.currentThemeMode == ThemeMode.dark
                ? 'Switch to Light Mode'
                : 'Switch to Dark Mode',
          ),
        ],
      ),
      body: Stack(
        children: [
          // Top curved background
          Container(
            height: 150,
            color: AppTheme.primaryColor,
          ),
          // Main content
          SingleChildScrollView(
            child: Column(
              children: [
                // Profile image section
                Center(
                  child: Column(
                    children: [
                      GestureDetector(
                        onTap: () => _showImageSourceDialog(true),
                        child: Hero(
                          tag: 'patient_photo_${widget.patient.id}',
                          child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                              image: _profileImage != null
                                  ? DecorationImage(
                                      image: FileImage(_profileImage!),
                                      fit: BoxFit.cover,
                                    )
                                  : (_profileImageUrl != null &&
                                          _profileImageUrl!.isNotEmpty
                                      ? DecorationImage(
                                          image:
                                              NetworkImage(_profileImageUrl!),
                                          fit: BoxFit.cover,
                                        )
                                      : null),
                            ),
                            child: (_profileImage == null &&
                                    (_profileImageUrl == null ||
                                        _profileImageUrl!.isEmpty))
                                ? Center(
                                    child: Text(
                                      _nameController.text.isNotEmpty
                                          ? _nameController.text[0]
                                              .toUpperCase()
                                          : 'P',
                                      style: const TextStyle(
                                        fontSize: 40,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.primaryColor,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => _showImageSourceDialog(true),
                        icon: const Icon(Icons.camera_alt,
                            color: Colors.white, size: 18),
                        label: const Text('Change Photo',
                            style: TextStyle(color: Colors.white)),
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.black26,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Form content
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.2),
                        spreadRadius: 2,
                        blurRadius: 5,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Personal Information Section
                          Row(
                            children: [
                              const Icon(Icons.person,
                                  color: AppTheme.primaryColor),
                              const SizedBox(width: 8),
                              const Text(
                                'Personal Information',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ],
                          ),
                          const Divider(
                              color: AppTheme.primaryColor, thickness: 0.5),
                          const SizedBox(height: 16),

                          // Name Field
                          TextFormField(
                            controller: _nameController,
                            decoration: InputDecoration(
                              labelText: 'Full Name',
                              prefixIcon:
                                  const Icon(Icons.person, color: Colors.grey),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                    color: AppTheme.primaryColor),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  vertical: 15, horizontal: 15),
                              filled: true,
                              fillColor: Theme.of(context)
                                      .inputDecorationTheme
                                      .fillColor ??
                                  Colors.grey.shade50,
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter patient name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Age and Gender Row
                          Row(
                            children: [
                              // Age Field
                              Expanded(
                                child: TextFormField(
                                  controller: _ageController,
                                  decoration: InputDecoration(
                                    labelText: 'Age',
                                    prefixIcon: const Icon(Icons.calendar_today,
                                        color: Colors.grey),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(
                                          color: Colors.grey.shade300),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(
                                          color: Colors.grey.shade300),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(
                                          color: AppTheme.primaryColor),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                        vertical: 15, horizontal: 15),
                                    filled: true,
                                    fillColor: Theme.of(context)
                                            .inputDecorationTheme
                                            .fillColor ??
                                        Colors.grey.shade50,
                                  ),
                                  keyboardType: TextInputType.number,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter age';
                                    }
                                    if (int.tryParse(value) == null) {
                                      return 'Please enter a valid age';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 16),

                              // Gender Dropdown
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: _gender,
                                  decoration: InputDecoration(
                                    labelText: 'Gender',
                                    prefixIcon: const Icon(Icons.people,
                                        color: Colors.grey),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(
                                          color: Colors.grey.shade300),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(
                                          color: Colors.grey.shade300),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: const BorderSide(
                                          color: AppTheme.primaryColor),
                                    ),
                                    contentPadding: const EdgeInsets.symmetric(
                                        vertical: 15, horizontal: 15),
                                    filled: true,
                                    fillColor: Theme.of(context)
                                            .inputDecorationTheme
                                            .fillColor ??
                                        Colors.grey.shade50,
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                        value: 'Female', child: Text('Female')),
                                    DropdownMenuItem(
                                        value: 'Male', child: Text('Male')),
                                    DropdownMenuItem(
                                        value: 'Other', child: Text('Other')),
                                  ],
                                  onChanged: (value) {
                                    setState(() {
                                      _gender = value!;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Phone Number Field
                          TextFormField(
                            controller: _phoneController,
                            decoration: InputDecoration(
                              labelText: 'Phone Number',
                              prefixIcon:
                                  const Icon(Icons.phone, color: Colors.grey),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                    color: AppTheme.primaryColor),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  vertical: 15, horizontal: 15),
                              filled: true,
                              fillColor: Theme.of(context)
                                      .inputDecorationTheme
                                      .fillColor ??
                                  Colors.grey.shade50,
                            ),
                            keyboardType: TextInputType.phone,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter phone number';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Blood Group Dropdown
                          DropdownButtonFormField<String>(
                            value: _bloodGroupController.text.isNotEmpty
                                ? _bloodGroupController.text
                                : null,
                            decoration: InputDecoration(
                              labelText: 'Blood Group (Optional)',
                              prefixIcon: const Icon(Icons.bloodtype,
                                  color: Colors.grey),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                    color: AppTheme.primaryColor),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  vertical: 15, horizontal: 15),
                              filled: true,
                              fillColor: Theme.of(context)
                                      .inputDecorationTheme
                                      .fillColor ??
                                  Colors.grey.shade50,
                            ),
                            items: [
                              const DropdownMenuItem<String>(
                                value: null,
                                child: Text('Select Blood Group'),
                              ),
                              ..._bloodGroups.map((String group) {
                                return DropdownMenuItem<String>(
                                  value: group,
                                  child: Text(group),
                                );
                              }).toList(),
                            ],
                            onChanged: (value) {
                              setState(() {
                                _bloodGroupController.text = value ?? '';
                              });
                            },
                          ),
                          const SizedBox(height: 16),

                          // Address Field
                          TextFormField(
                            controller: _addressController,
                            decoration: InputDecoration(
                              labelText: 'Address',
                              prefixIcon:
                                  const Icon(Icons.home, color: Colors.grey),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                    color: AppTheme.primaryColor),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  vertical: 15, horizontal: 15),
                              filled: true,
                              fillColor: Theme.of(context)
                                      .inputDecorationTheme
                                      .fillColor ??
                                  Colors.grey.shade50,
                            ),
                            maxLines: 2,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter address';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // Emergency Contact Field
                          TextFormField(
                            controller: _emergencyContactController,
                            decoration: InputDecoration(
                              labelText: 'Emergency Contact (Optional)',
                              prefixIcon: const Icon(Icons.emergency,
                                  color: Colors.grey),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: const BorderSide(
                                    color: AppTheme.primaryColor),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  vertical: 15, horizontal: 15),
                              filled: true,
                              fillColor: Theme.of(context)
                                      .inputDecorationTheme
                                      .fillColor ??
                                  Colors.grey.shade50,
                            ),
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 24),

                          // ID Proof Section
                          Row(
                            children: [
                              const Icon(Icons.badge,
                                  color: AppTheme.primaryColor),
                              const SizedBox(width: 8),
                              const Text(
                                'ID Proof',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            ],
                          ),
                          const Divider(
                              color: AppTheme.primaryColor, thickness: 0.5),
                          const SizedBox(height: 16),

                          // ID Proof Upload
                          GestureDetector(
                            onTap: () => _showImageSourceDialog(false),
                            child: Container(
                              height: 150,
                              decoration: BoxDecoration(
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.grey.shade800
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.grey.shade300,
                                  width: 1,
                                ),
                              ),
                              child: _idProofImage != null
                                  ? Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: Image.file(
                                            _idProofImage!,
                                            fit: BoxFit.cover,
                                            width: double.infinity,
                                          ),
                                        ),
                                        Positioned(
                                          bottom: 0,
                                          left: 0,
                                          right: 0,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 8),
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.bottomCenter,
                                                end: Alignment.topCenter,
                                                colors: [
                                                  Colors.black.withOpacity(0.7),
                                                  Colors.transparent,
                                                ],
                                              ),
                                            ),
                                            child: const Center(
                                              child: Text(
                                                'Tap to change',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : _idProofImageUrl != null &&
                                          _idProofImageUrl!.isNotEmpty
                                      ? Stack(
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                              child: Image.network(
                                                _idProofImageUrl!,
                                                fit: BoxFit.cover,
                                                width: double.infinity,
                                                errorBuilder: (context, error,
                                                    stackTrace) {
                                                  developer.log(
                                                      'Error loading ID proof image: $error',
                                                      name: 'PatientEditScreen',
                                                      error: error);
                                                  return Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      const Icon(
                                                        Icons.broken_image,
                                                        size: 40,
                                                        color: AppTheme
                                                            .primaryColor,
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Text(
                                                        'Error loading image',
                                                        style: TextStyle(
                                                          color:
                                                              Colors.grey[700],
                                                        ),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      const Text(
                                                        'Tap to upload new image',
                                                        style: TextStyle(
                                                          color: AppTheme
                                                              .primaryColor,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                      ),
                                                    ],
                                                  );
                                                },
                                              ),
                                            ),
                                            Positioned(
                                              bottom: 0,
                                              left: 0,
                                              right: 0,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        vertical: 8),
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    begin:
                                                        Alignment.bottomCenter,
                                                    end: Alignment.topCenter,
                                                    colors: [
                                                      Colors.black
                                                          .withOpacity(0.7),
                                                      Colors.transparent,
                                                    ],
                                                  ),
                                                ),
                                                child: const Center(
                                                  child: Text(
                                                    'Tap to change',
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        )
                                      : Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(
                                              Icons.upload_file,
                                              size: 40,
                                              color: AppTheme.primaryColor,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              'Upload ID Proof',
                                              style: TextStyle(
                                                color: Theme.of(context)
                                                            .brightness ==
                                                        Brightness.dark
                                                    ? Colors.grey[400]
                                                    : Colors.grey[700],
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Tap to upload',
                                              style: TextStyle(
                                                color: Theme.of(context)
                                                            .brightness ==
                                                        Brightness.dark
                                                    ? Colors.grey[500]
                                                    : Colors.grey[600],
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                            ),
                          ),
                          const SizedBox(height: 32),

                          // Update Button
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _updatePatient,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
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
                                      'UPDATE PATIENT',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
