import 'package:flutter/material.dart';
import 'package:healora/models/patient.dart';
import 'package:healora/screens/nurse_profile_screen.dart';
import 'package:healora/screens/patient_registration_screen.dart';
import 'package:healora/utils/theme.dart';
import 'package:healora/widgets/patient_card.dart';
import 'package:healora/screens/login_screen.dart';
import 'package:healora/widgets/heart_with_ecg.dart';
import 'package:healora/services/api_service.dart';
import 'package:healora/screens/patient_edit_screen.dart';
import 'dart:developer' as developer;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:healora/services/storage_service.dart';

class HomeScreen extends StatefulWidget {
  final Function toggleThemeMode;
  final ThemeMode currentThemeMode;

  const HomeScreen({
    super.key,
    required this.toggleThemeMode,
    required this.currentThemeMode,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  List<Patient> _allPatients = [];
  List<Patient> _filteredPatients = [];
  List<Patient> _todayVisits = [];
  bool _isLoading = true;
  String _errorMessage = '';
  String _nurseName = '';
  String? _nursePhotoUrl;
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _checkAuthAndLoadData();
  }

  // Add this new method to check authentication before loading data
  Future<void> _checkAuthAndLoadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Check if user is authenticated
      final isAuthenticated = await ApiService.isAuthenticated();

      if (!isAuthenticated) {
        developer.log('User not authenticated, redirecting to login',
            name: 'HomeScreen');
        // Navigate to login screen
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
                builder: (context) => LoginScreen(
                      toggleThemeMode: widget.toggleThemeMode,
                      currentThemeMode: widget.currentThemeMode,
                    )),
            (route) => false,
          );
        }
        return;
      }

      // User is authenticated, load data
      await _loadNurseInfo();
      await _loadPatients();
    } catch (e) {
      developer.log('Error checking authentication: $e',
          name: 'HomeScreen', error: e);
      setState(() {
        _errorMessage = 'Authentication error: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadNurseInfo() async {
    try {
      // First try to get nurse info from ApiService's memory cache
      final nurseInfo = await ApiService.getNurseInfo();

      if (nurseInfo['name'] != null &&
          nurseInfo['name'].toString().isNotEmpty) {
        developer.log('Loaded nurse info from memory: ${nurseInfo['name']}',
            name: 'HomeScreen');

        setState(() {
          _nurseName = nurseInfo['name'];
          _nursePhotoUrl = nurseInfo['photoUrl'];
          _isAdmin = nurseInfo['isAdmin'] ?? false;
        });
        return;
      }

      // If not available in memory, try to get from API
      developer.log('Nurse info not found in memory, fetching from API',
          name: 'HomeScreen');
      final apiNurseInfo = await ApiService.getNurseProfile();

      if (apiNurseInfo != null) {
        developer.log('Loaded nurse info from API: ${apiNurseInfo['name']}',
            name: 'HomeScreen');

        setState(() {
          _nurseName = apiNurseInfo['name'] as String;
          _nursePhotoUrl = apiNurseInfo['photoUrl'] as String?;
          _isAdmin = apiNurseInfo['isAdmin'] as bool? ?? false;
        });
      }
    } catch (e) {
      developer.log('Error loading nurse info: $e',
          name: 'HomeScreen', error: e);
      // Don't set error state here, just log it
      // We'll still try to load patients even if nurse info fails

      // Set default values
      setState(() {
        _nurseName = 'Nurse';
        _isAdmin = false;
      });
    }
  }

  Future<void> _loadPatients() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Get all patients from API
      final patients = await ApiService.getAllPatients();
      developer.log('Loaded ${patients.length} patients', name: 'HomeScreen');

      // Get today's patients from API with better error handling
      List<Patient> todayPatients = [];
      try {
        todayPatients = await ApiService.getTodayPatients();
        developer.log('Loaded ${todayPatients.length} today patients',
            name: 'HomeScreen');
      } catch (e) {
        developer.log('Error loading today patients: $e', name: 'HomeScreen');
        // Continue with empty today patients list
      }

      setState(() {
        _allPatients = patients;
        _filteredPatients = List.from(patients);
        _todayVisits = todayPatients;
        _isLoading = false;
      });
    } catch (e) {
      developer.log('Error loading patients: $e', name: 'HomeScreen', error: e);
      setState(() {
        _errorMessage = 'Failed to load patients: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  void _filterPatients(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredPatients = List.from(_allPatients);
      } else {
        _filteredPatients = _allPatients
            .where((patient) =>
                patient.name.toLowerCase().contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  void _navigateToNurseProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NurseProfileScreen(
          toggleThemeMode: widget.toggleThemeMode,
          currentThemeMode: widget.currentThemeMode,
        ),
      ),
    );
  }

  void _toggleDarkMode() {
    developer.log('Toggling dark mode from HomeScreen', name: 'HomeScreen');
    widget.toggleThemeMode();
  }

  void _logout() async {
    try {
      // Clear API service data
      await ApiService.logout();

      // Clear all stored data
      await StorageService.clear();

      // Clear in-memory nurse info
      setState(() {
        _nurseName = '';
        _nursePhotoUrl = null;
        _isAdmin = false;
      });

      // Navigate to login screen and clear all previous routes
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
              builder: (context) => LoginScreen(
                    toggleThemeMode: widget.toggleThemeMode,
                    currentThemeMode: widget.currentThemeMode,
                  )),
          (route) => false, // This removes all previous routes
        );
      }
    } catch (e) {
      developer.log('Error during logout: $e', name: 'HomeScreen', error: e);

      // Even if there's an error, still navigate to login
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
              builder: (context) => LoginScreen(
                    toggleThemeMode: widget.toggleThemeMode,
                    currentThemeMode: widget.currentThemeMode,
                  )),
          (route) => false,
        );
      }
    }
  }

  Future<void> _refreshPatients() async {
    await _loadPatients();
  }

  void _navigateToEditPatient(Patient patient) async {
    developer.log('Navigating to edit patient: ${patient.name}',
        name: 'HomeScreen');
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PatientEditScreen(
          patient: patient,
          toggleThemeMode: widget.toggleThemeMode,
          currentThemeMode: widget.currentThemeMode,
        ),
      ),
    );

    // If we got a result back (updated patient), refresh the list
    if (result != null) {
      developer.log('Patient updated, refreshing list', name: 'HomeScreen');
      _loadPatients();
    }
    // Refresh patient list regardless
    _loadPatients();
  }

  @override
  Widget build(BuildContext context) {
    // Check the current theme mode
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const SizedBox(
              width: 24,
              height: 24,
              child: HeartWithECG(
                size: 24,
                heartColor: Color(0xFFE53935),
              ),
            ),
            const SizedBox(width: 8),
            const Text('Healora'),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            offset: const Offset(0, 45),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            onSelected: (value) {
              if (value == 'profile') {
                _navigateToNurseProfile();
              } else if (value == 'darkMode') {
                _toggleDarkMode();
              } else if (value == 'logout') {
                _logout();
              }
            },
            itemBuilder: (context) => [
              // Nurse profile header (non-selectable)
              PopupMenuItem<String>(
                enabled: false,
                padding: EdgeInsets.zero,
                child: Container(
                  width: 280,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(15),
                      topRight: Radius.circular(15),
                    ),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 35,
                        backgroundColor: Colors.white.withOpacity(0.2),
                        backgroundImage: _nursePhotoUrl != null &&
                                _nursePhotoUrl!.isNotEmpty &&
                                !_nursePhotoUrl!.startsWith('file:///')
                            ? NetworkImage(_nursePhotoUrl!)
                            : null,
                        child: (_nursePhotoUrl == null ||
                                _nursePhotoUrl!.isEmpty ||
                                _nursePhotoUrl!.startsWith('file:///'))
                            ? Text(
                                _nurseName.isNotEmpty
                                    ? _nurseName[0].toUpperCase()
                                    : 'N',
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              )
                            : null,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _nurseName.isNotEmpty ? _nurseName : 'Nurse',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      // Display role if admin
                      if (_isAdmin)
                        const Text(
                          'Administrator',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // View Profile Option
              PopupMenuItem<String>(
                value: 'profile',
                child: Row(
                  children: [
                    const Icon(Icons.person),
                    const SizedBox(width: 10),
                    const Text('View Nurse Profile'),
                  ],
                ),
              ),
              // Dark Mode Toggle
              PopupMenuItem<String>(
                value: 'darkMode',
                child: Row(
                  children: [
                    Icon(isDarkMode ? Icons.light_mode : Icons.dark_mode),
                    const SizedBox(width: 10),
                    Text(isDarkMode
                        ? 'Switch to Light Mode'
                        : 'Switch to Dark Mode'),
                  ],
                ),
              ),
              // Logout Option
              const PopupMenuItem<String>(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 10),
                    Text('Logout', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
            child: Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: Colors.white.withOpacity(0.2),
                    backgroundImage: _nursePhotoUrl != null &&
                            _nursePhotoUrl!.isNotEmpty &&
                            !_nursePhotoUrl!.startsWith('file:///')
                        ? NetworkImage(_nursePhotoUrl!)
                        : null,
                    child: (_nursePhotoUrl == null ||
                            _nursePhotoUrl!.isEmpty ||
                            _nursePhotoUrl!.startsWith('file:///'))
                        ? Text(
                            _nurseName.isNotEmpty
                                ? _nurseName[0].toUpperCase()
                                : 'N',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _nurseName.isNotEmpty ? _nurseName.split(' ')[0] : 'Nurse',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 16,
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'All Patients'),
            Tab(text: 'Today\'s Visits'),
          ],
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search patients...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _filterPatients('');
                        },
                      )
                    : null,
              ),
              onChanged: _filterPatients,
            ),
          ),
          Expanded(
            child: _isLoading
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
                              onPressed: _refreshPatients,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _refreshPatients,
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            // All Patients Tab
                            _filteredPatients.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No patients found',
                                      style: TextStyle(
                                          fontSize: 16,
                                          color: AppTheme.lightTextColor),
                                    ),
                                  )
                                : ListView.builder(
                                    itemCount: _filteredPatients.length,
                                    padding: const EdgeInsets.all(16),
                                    itemBuilder: (context, index) {
                                      final patient = _filteredPatients[index];
                                      return PatientCard(
                                        patient: patient,
                                        onEdit: () =>
                                            _navigateToEditPatient(patient),
                                      );
                                    },
                                  ),

                            // Today's Visits Tab
                            _todayVisits.isEmpty
                                ? const Center(
                                    child: Text(
                                      'No visits scheduled for today',
                                      style: TextStyle(
                                          fontSize: 16,
                                          color: AppTheme.lightTextColor),
                                    ),
                                  )
                                : ListView.builder(
                                    itemCount: _todayVisits.length,
                                    padding: const EdgeInsets.all(16),
                                    itemBuilder: (context, index) {
                                      final patient = _todayVisits[index];
                                      return PatientCard(
                                        patient: patient,
                                        onEdit: () =>
                                            _navigateToEditPatient(patient),
                                      );
                                    },
                                  ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const PatientRegistrationScreen(),
            ),
          );

          // Refresh patient list when returning from registration
          if (result == true) {
            _loadPatients();
          }
        },
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.add),
      ),
    );
  }
}
