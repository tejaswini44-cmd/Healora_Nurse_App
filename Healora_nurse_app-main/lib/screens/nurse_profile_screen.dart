import 'package:flutter/material.dart';
import 'package:healora/utils/theme.dart';
import 'package:healora/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class NurseProfileScreen extends StatefulWidget {
  final Function toggleThemeMode;
  final ThemeMode currentThemeMode;

  const NurseProfileScreen({
    super.key,
    required this.toggleThemeMode,
    required this.currentThemeMode,
  });

  @override
  State<NurseProfileScreen> createState() => _NurseProfileScreenState();
}

class _NurseProfileScreenState extends State<NurseProfileScreen> {
  bool _isLoading = true;
  String _errorMessage = '';
  Map<String, dynamic> _nurseData = {};

  @override
  void initState() {
    super.initState();
    _loadNurseProfile();
  }

  Future<void> _loadNurseProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // First try to get nurse profile from API
      final nurseProfile = await ApiService.getNurseProfile();
      setState(() {
        _nurseData = nurseProfile;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading nurse profile from API: $e');

      // If API fails, try to get basic info from SharedPreferences
      try {
        final prefs = await SharedPreferences.getInstance();
        final userData = prefs.getString('user');

        if (userData != null) {
          final user = jsonDecode(userData);
          setState(() {
            _nurseData = {
              'id': user['id'],
              'name': user['name'],
              'email': user['email'],
              // Default values for other fields
              'phoneNumber': 'Not available',
              'experience': 'Not available',
              'nurseId': 'Not available',
            };
            _isLoading = false;
          });
        } else {
          setState(() {
            _errorMessage = 'Failed to load nurse profile';
            _isLoading = false;
          });
        }
      } catch (e) {
        print('Error loading nurse data from SharedPreferences: $e');
        setState(() {
          _errorMessage = 'Failed to load nurse profile';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nurse Profile'),
        elevation: 0,
        actions: [
          // Add dark mode toggle in the app bar
          IconButton(
            icon: Icon(
              widget.currentThemeMode == ThemeMode.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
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
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _errorMessage,
                        style: const TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadNurseProfile,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  child: Column(
                    children: [
                      // Header section with profile image and name
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.only(bottom: 24),
                        decoration: const BoxDecoration(
                          color: AppTheme.primaryColor,
                          borderRadius: BorderRadius.only(
                            bottomLeft: Radius.circular(30),
                            bottomRight: Radius.circular(30),
                          ),
                        ),
                        child: Column(
                          children: [
                            const SizedBox(height: 20),
                            CircleAvatar(
                              radius: 60,
                              backgroundColor: Colors.white,
                              backgroundImage: _nurseData['photoUrl'] != null
                                  ? NetworkImage(_nurseData['photoUrl'])
                                  : const NetworkImage(
                                      'https://randomuser.me/api/portraits/women/44.jpg'),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _nurseData['name'] ?? "Nurse",
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            // Removed "Head Nurse" container
                          ],
                        ),
                      ),
                      // Information cards
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Personal Information",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildInfoCard(
                              icon: Icons.badge_outlined,
                              title: "Nurse ID",
                              value: _nurseData['nurseId'] ?? "NH-21093",
                            ),
                            _buildInfoCard(
                              icon: Icons.email_outlined,
                              title: "Email",
                              value: _nurseData['email'] ?? "nurse@healora.com",
                            ),
                            _buildInfoCard(
                              icon: Icons.phone_outlined,
                              title: "Phone",
                              value: _nurseData['phoneNumber'] ??
                                  "+1 (555) 123-4567",
                            ),
                            _buildInfoCard(
                              icon: Icons.work_outline_rounded,
                              title: "Experience",
                              value:
                                  _nurseData['experience'] ?? "Not specified",
                            ),
                            _buildInfoCard(
                              icon: Icons.local_hospital_outlined,
                              title: "Department",
                              value:
                                  _nurseData['department'] ?? "Emergency Care",
                            ),
                            _buildInfoCard(
                              icon: Icons.emergency_outlined,
                              title: "Emergency Contact",
                              value: _nurseData['emergencyContact'] ??
                                  "Not specified",
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: AppTheme.primaryColor,
                size: 28,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
