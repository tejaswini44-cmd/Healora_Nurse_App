import 'package:flutter/material.dart';
import 'package:healora/models/patient.dart';
import 'package:healora/screens/medical_record_screen.dart';
import 'package:healora/utils/theme.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:healora/services/api_service.dart';
import 'package:healora/utils/image_picker_utils.dart';

class PatientRegistrationScreen extends StatefulWidget {
  const PatientRegistrationScreen({super.key});

  @override
  State<PatientRegistrationScreen> createState() =>
      _PatientRegistrationScreenState();
}

class _PatientRegistrationScreenState extends State<PatientRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _emergencyContactController = TextEditingController();

  String _gender = 'Female';
  String? _bloodGroup; // Added blood group variable
  File? _profileImage;
  File? _idProofImage;
  bool _isLoading = false;

  // List of blood groups
  final List<String> _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-'
  ];

  void _showImageSourceDialog(bool isProfile) {
    ImagePickerUtils.showImageSourceDialog(
      context: context,
      title: isProfile ? 'Select Profile Photo' : 'Select ID Proof',
    ).then((file) {
      if (file != null) {
        setState(() {
          if (isProfile) {
            _profileImage = file;
          } else {
            _idProofImage = file;
          }
        });
      }
    });
  }

  void _registerPatient() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Prepare patient data
        final patientData = {
          'fullname': _nameController.text,
          'age': _ageController.text.isNotEmpty
              ? int.parse(_ageController.text)
              : null,
          'gender': _gender,
          'phone': _phoneController.text,
          'address': _addressController.text,
          'emergency_contact': _emergencyContactController.text.isNotEmpty
              ? _emergencyContactController.text
              : null,
          'blood_group': _bloodGroup,
        };

        // Add profile image if available
        if (_profileImage != null) {
          patientData['profile_image'] = _profileImage;
        }

        // Add ID proof image if available
        if (_idProofImage != null) {
          patientData['id_proof_image'] = _idProofImage;
        }

        // Call API to create patient
        final newPatient = await ApiService.createPatient(patientData);

        if (mounted) {
          // Return to home screen with success flag
          Navigator.pop(context, true);

          // Navigate to medical record screen
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MedicalRecordScreen(
                patient: newPatient,
                isNewPatient: true,
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Registration failed: ${e.toString()}'),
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
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _emergencyContactController.dispose();
    super.dispose();
  }

  Widget _buildIdOption(IconData icon, String label) {
    return Column(
      children: [
        Icon(
          icon,
          color: AppTheme.primaryColor,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Patient Registration'),
      ),
      // Use SafeArea to avoid system UI overlaps
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Profile photo section - reduced vertical spacing
                  Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: () => _showImageSourceDialog(true),
                          child: Hero(
                            tag: 'profile_photo_new',
                            child: CircleAvatar(
                              radius: 40, // Further reduced from 45
                              backgroundColor:
                                  AppTheme.primaryColor.withOpacity(0.1),
                              backgroundImage: _profileImage != null
                                  ? FileImage(_profileImage!)
                                  : null,
                              child: _profileImage == null
                                  ? const Icon(
                                      Icons.person_add,
                                      size: 30, // Further reduced from 35
                                      color: AppTheme.primaryColor,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4), // Further reduced from 6
                        TextButton.icon(
                          onPressed: () => _showImageSourceDialog(true),
                          icon: const Icon(Icons.camera_alt, size: 16),
                          label: const Text('Add Photo',
                              style: TextStyle(fontSize: 12)),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            minimumSize:
                                const Size(0, 30), // Reduce minimum height
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8), // Further reduced from 12

                  // Personal Information section
                  const Text(
                    'Personal Information',
                    style: TextStyle(
                      fontSize: 16, // Reduced from 18
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8), // Further reduced from 12

                  // Form fields with reduced spacing
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person),
                      contentPadding: EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16), // Reduced padding
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter patient name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8), // Further reduced from 12

                  // Age and Gender row
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _ageController,
                          decoration: const InputDecoration(
                            labelText: 'Age',
                            prefixIcon: Icon(Icons.calendar_today),
                            contentPadding: EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 16), // Reduced padding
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
                      const SizedBox(width: 12), // Reduced from 16
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _gender,
                          decoration: const InputDecoration(
                            labelText: 'Gender',
                            prefixIcon: Icon(Icons.people),
                            contentPadding: EdgeInsets.symmetric(
                                vertical: 12,
                                horizontal: 16), // Reduced padding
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
                  const SizedBox(height: 8), // Further reduced from 12

                  // Blood Group dropdown - NEW
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.red.withOpacity(0.3)),
                      borderRadius: BorderRadius.circular(8),
                      color: Colors.red.withOpacity(0.05),
                    ),
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    child: DropdownButtonFormField<String>(
                      value: _bloodGroup,
                      decoration: const InputDecoration(
                        labelText: 'Blood Group',
                        labelStyle: TextStyle(fontWeight: FontWeight.bold),
                        prefixIcon: Icon(Icons.bloodtype, color: Colors.red),
                        contentPadding:
                            EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        border: InputBorder.none,
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('Unknown'),
                        ),
                        ..._bloodGroups.map((String group) {
                          return DropdownMenuItem<String>(
                            value: group,
                            child: Text(group,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w500)),
                          );
                        }).toList(),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _bloodGroup = value;
                        });
                      },
                      icon:
                          const Icon(Icons.arrow_drop_down, color: Colors.red),
                      dropdownColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Phone number field
                  TextFormField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      prefixIcon: Icon(Icons.phone),
                      contentPadding: EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16), // Reduced padding
                    ),
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter phone number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8), // Further reduced from 12

                  // Address field - reduced max lines
                  TextFormField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: 'Address',
                      prefixIcon: Icon(Icons.home),
                      contentPadding: EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16), // Reduced padding
                    ),
                    maxLines: 1, // Reduced from 2
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8), // Further reduced from 12

                  // Emergency contact field
                  TextFormField(
                    controller: _emergencyContactController,
                    decoration: const InputDecoration(
                      labelText: 'Emergency Contact (Optional)',
                      prefixIcon: Icon(Icons.emergency),
                      contentPadding: EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16), // Reduced padding
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12), // Further reduced from 16

                  // ID Proof section
                  const Text(
                    'ID Proof',
                    style: TextStyle(
                      fontSize: 16, // Reduced from 18
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8), // Further reduced from 12

                  // ID Proof card with reduced height
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: _idProofImage != null
                            ? AppTheme.primaryColor
                            : Colors.grey.shade300,
                        width: 1,
                      ),
                    ),
                    child: InkWell(
                      onTap: () => _showImageSourceDialog(false),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 90, // Significantly reduced from 120
                        width: double.infinity,
                        padding: const EdgeInsets.all(12), // Reduced from 16
                        child: _idProofImage != null
                            ? Column(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.file(
                                        _idProofImage!,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6), // Reduced from 8
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.check_circle,
                                        color: Colors.green,
                                        size: 14, // Reduced from 16
                                      ),
                                      const SizedBox(
                                          width: 6), // Reduced from 8
                                      const Text(
                                        'ID Proof Uploaded',
                                        style: TextStyle(
                                          color: Colors.green,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12, // Reduced font size
                                        ),
                                      ),
                                      const Spacer(),
                                      TextButton.icon(
                                        onPressed: () =>
                                            _showImageSourceDialog(false),
                                        icon: const Icon(Icons.edit, size: 14),
                                        label: const Text('Change',
                                            style: TextStyle(fontSize: 12)),
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryColor
                                          .withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.badge_outlined,
                                      size: 24,
                                      color: AppTheme.primaryColor,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Text(
                                          'Upload ID Proof Document',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          'Tap to upload government-issued ID',
                                          style: TextStyle(
                                            color: Colors.grey[600],
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.camera_alt,
                                          size: 18,
                                          color: AppTheme.primaryColor),
                                      const SizedBox(height: 2),
                                      Text('Upload',
                                          style: TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey[600])),
                                    ],
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Register button
                  SizedBox(
                    width: double.infinity,
                    height: 45, // Reduced from default height
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _registerPatient,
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
                              'REGISTER & CONTINUE',
                              style: TextStyle(
                                fontSize: 14, // Reduced from 16
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16), // Added bottom padding
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
