import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../models/patient.dart';
import '../models/medical_record.dart';
import '../models/prescription.dart';
import '../models/lab_report.dart';
import '../models/vitals.dart';
import 'package:path/path.dart' as path;
import 'package:mime/mime.dart';
import 'package:flutter/foundation.dart';
import '../services/storage_service.dart';

// Add import for NetworkUtils and ServerConfig
import '../utils/network_utils.dart';
import '../utils/server_config.dart';
import 'dart:developer' as developer;
import 'package:intl/intl.dart';

class ApiService {
  // Dynamic server URLs that will be set at runtime
  static String baseUrl = '';
  static String serverUrl = '';
  static bool _isInitialized = false;

  // Timeout durations
  static const Duration connectionTimeout = Duration(seconds: 100);
  static const Duration receiveTimeout = Duration(seconds: 100);

  // Token storage key
  static const String tokenKey = 'auth_token';
  static const String emailKey = 'temp_email';
  static const String resetTokenKey = 'reset_token';

  // In-memory token storage
  static String? _authToken;
  static String? _tempEmail;
  static String? _resetToken;
  static String? _nurseName;
  static bool? _isAdmin;
  static String? _nursePhotoUrl;

  static String _hardcodedServerIp = 'http://172.20.10.9:3000';
  // Initialize the API service
  static Future<void> initialize() async {
    if (_isInitialized) return;

    debugPrint('Initializing ApiService...');

    // Initialize storage service first
    await StorageService.initialize();

    // serverUrl = _hardcodedServerIp;
    // baseUrl = '$serverUrl/api';
    // _isInitialized = true;
    // debugPrint('ApiService initialized with HARDCODED server: $serverUrl');
    // debugPrint('Ensure your backend server is running at $_hardcodedServerIp and is accessible from your phone.');
    // Try to auto-discover the server
    debugPrint('ApiService attempting to get server URL from ServerConfig...');
    final discoveredUrl = await ServerConfig.autoDiscoverServer();

    if (discoveredUrl != null) {
      serverUrl = discoveredUrl;
      baseUrl = '$serverUrl/api';
      _isInitialized = true;
      debugPrint('ApiService initialized with server: $serverUrl');
    } else {
      // If auto-discovery fails, use port 3000 as default
      serverUrl = 'http://localhost:3000'; // Changed default
      baseUrl = '$serverUrl/api';
      _isInitialized = true;
      debugPrint('ApiService initialized with default server: $serverUrl');
    }
  }

  // Get stored token with better error handling
  static Future<String?> getToken() async {
    try {
      // First check in-memory
      if (_authToken != null && _authToken!.isNotEmpty) {
        debugPrint('Using in-memory token');
        return _authToken;
      }

      // Then try storage service
      final storedToken = await StorageService.getString(tokenKey);
      if (storedToken != null && storedToken.isNotEmpty) {
        debugPrint('Using stored token from StorageService');
        _authToken = storedToken; // Update in-memory cache
        return storedToken;
      }

      debugPrint('No token found in memory or storage');
      return null;
    } catch (e) {
      debugPrint('Error getting token: $e');
      return null;
    }
  }

  // Check if user is authenticated
  static Future<bool> isAuthenticated() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // Store token
  static Future<void> storeToken(String token) async {
    try {
      // Store in memory
      _authToken = token;

      // Also try storage service
      await StorageService.setString(tokenKey, token);
    } catch (e) {
      debugPrint('Error storing token: $e');
    }
  }

  // Clear token (logout)
  static Future<void> clearToken() async {
    try {
      // Clear from memory
      _authToken = null;

      // Also try storage service
      await StorageService.remove(tokenKey);
    } catch (e) {
      debugPrint('Error clearing token: $e');
    }
  }

  // Store email temporarily (for password reset)
  static Future<void> storeEmail(String email) async {
    try {
      // Store in memory
      _tempEmail = email;

      // Also try storage service
      await StorageService.setString(emailKey, email);
    } catch (e) {
      debugPrint('Error storing email: $e');
    }
  }

  // Get stored email
  static Future<String?> getEmail() async {
    try {
      // First check in-memory
      if (_tempEmail != null) {
        return _tempEmail;
      }

      // Then try storage service
      return await StorageService.getString(emailKey);
    } catch (e) {
      debugPrint('Error getting email: $e');
      return null;
    }
  }

  // Store reset token
  static Future<void> storeResetToken(String token) async {
    try {
      // Store in memory
      _resetToken = token;

      // Also try storage service
      await StorageService.setString(resetTokenKey, token);
    } catch (e) {
      debugPrint('Error storing reset token: $e');
    }
  }

  // Get reset token
  static Future<String?> getResetToken() async {
    try {
      // First check in-memory
      if (_resetToken != null) {
        return _resetToken;
      }

      // Then try storage service
      return await StorageService.getString(resetTokenKey);
    } catch (e) {
      debugPrint('Error getting reset token: $e');
      return null;
    }
  }

  // Clear stored email and reset token
  static Future<void> clearResetData() async {
    try {
      // Clear from memory
      _tempEmail = null;
      _resetToken = null;

      // Also try storage service
      await StorageService.remove(emailKey);
      await StorageService.remove(resetTokenKey);
    } catch (e) {
      debugPrint('Error clearing reset data: $e');
    }
  }

  // Store nurse info
  static Future<void> storeNurseInfo(
      String name, bool isAdmin, String? photoUrl) async {
    try {
      // Store in memory
      _nurseName = name;
      _isAdmin = isAdmin;
      _nursePhotoUrl = photoUrl;

      // Also try storage service
      await StorageService.setString('nurseName', name);
      await StorageService.setBool('isAdmin', isAdmin);
      if (photoUrl != null) {
        await StorageService.setString('nursePhotoUrl', photoUrl);
      } else {
        await StorageService.remove('nursePhotoUrl');
      }
    } catch (e) {
      debugPrint('Error storing nurse info: $e');
    }
  }

  // Get nurse info
  static Future<Map<String, dynamic>> getNurseInfo() async {
    try {
      // First check in-memory
      if (_nurseName != null) {
        return {
          'name': _nurseName,
          'isAdmin': _isAdmin ?? false,
          'photoUrl': _nursePhotoUrl,
        };
      }

      // Then try storage service
      final name = await StorageService.getString('nurseName') ?? '';
      final isAdmin = await StorageService.getBool('isAdmin') ?? false;
      final photoUrl = await StorageService.getString('nursePhotoUrl');

      return {
        'name': name,
        'isAdmin': isAdmin,
        'photoUrl': photoUrl,
      };
    } catch (e) {
      debugPrint('Error getting nurse info: $e');
      return {
        'name': '',
        'isAdmin': false,
        'photoUrl': null,
      };
    }
  }

  // Helper method to construct headers with auth token
  static Future<Map<String, String>> _getHeaders() async {
    final token = await getToken();
    final headers = {
      'Content-Type': 'application/json',
    };

    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    } else {
      debugPrint('WARNING: No auth token available for API request');
    }

    return headers;
  }

  // Helper method to construct multipart request headers
  static Future<Map<String, String>> _getMultipartHeaders() async {
    final token = await getToken();
    return {
      'Authorization': token != null ? 'Bearer $token' : '',
    };
  }

  // Helper method to construct full URL for API endpoints
  static String _constructUrl(String endpoint) {
    return '$baseUrl/$endpoint';
  }

  // Helper method to construct full URL for image paths
  static String _constructFullUrl(String? path) {
    if (path == null || path.isEmpty) return '';

    // If the path is already a full URL, return it
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }

    // If the path is an API endpoint, construct the full URL
    if (path.startsWith('/api/')) {
      return serverUrl + path;
    }

    // Handle paths that start with a slash
    if (path.startsWith('/')) {
      return serverUrl + path;
    }

    // Otherwise, append the path to the server URL
    return '$serverUrl/$path';
  }

  // Add a new method to get authenticated image URL
  static Future<String> getAuthenticatedUrl(String url) async {
    // For image URLs, we'll use the Authorization header instead of query parameters
    // So just return the original URL as we'll handle auth in the NetworkImageWithAuth class
    return url;
  }

  // Login with improved error handling and timeout management
  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    // Make sure the API service is initialized
    if (!_isInitialized) {
      await initialize();
    }

    debugPrint('Attempting login for: $email');
    debugPrint('Using server URL: $serverUrl');

    // Create a client with timeout
    final client = http.Client();

    try {
      final url = _constructUrl('auth/login');
      debugPrint('Sending login request to: $url');

      // Create the request
      final request = http.Request('POST', Uri.parse(url));
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode({'email': email, 'password': password});

      // Send the request with timeout
      final streamedResponse = await client.send(request).timeout(
        connectionTimeout,
        onTimeout: () {
          throw TimeoutException(
              'Connection timeout. Server took too long to respond.');
        },
      );

      // Get the response
      final response = await http.Response.fromStream(streamedResponse).timeout(
        receiveTimeout,
        onTimeout: () {
          throw TimeoutException(
              'Receive timeout. Server took too long to send data.');
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        debugPrint('Login successful for: $email');

        // Make sure token exists in response
        if (data['token'] == null || data['token'].toString().isEmpty) {
          throw Exception('No token received from server');
        }

        // Store token and log it for debugging
        final token = data['token'].toString();
        debugPrint('Token received, length: ${token.length}');

        // Store token both in memory and persistent storage
        _authToken = token;
        await StorageService.setString(tokenKey, token);

        // Verify token was stored
        final storedToken = await getToken();
        debugPrint(
            'Token verification: ${storedToken != null ? 'Token retrieved successfully' : 'Failed to retrieve token'}');

        // Store nurse info in memory and persistent storage
        await storeNurseInfo(
            data['name'] ?? '',
            data['isAdmin'] ?? false,
            data['photoUrl'] != null && data['photoUrl'].toString().isNotEmpty
                ? getFullUrl(data['photoUrl'])
                : null);

        return data;
      } else {
        // Try to parse error message
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ??
              'Login failed with status code: ${response.statusCode}';
        } catch (e) {
          errorMessage =
              'Login failed with status code: ${response.statusCode}';
        }
        debugPrint('Login failed: $errorMessage');
        throw Exception(errorMessage);
      }
    } finally {
      // Always close the client
      client.close();
    }
  }

  // Logout
  static Future<void> logout() async {
    try {
      // Clear token from both memory and storage
      await clearToken();

      // Clear nurse info from memory
      _nurseName = null;
      _isAdmin = null;
      _nursePhotoUrl = null;
      _tempEmail = null;
      _resetToken = null;

      // Clear all stored data
      await StorageService.clear();

      debugPrint('User logged out successfully');
    } catch (e) {
      debugPrint('Error during logout: $e');
      // Still clear memory even if storage fails
      _authToken = null;
      _nurseName = null;
      _isAdmin = null;
      _nursePhotoUrl = null;
      _tempEmail = null;
      _resetToken = null;
    }
  }

  // Forgot password
  static Future<Map<String, dynamic>> forgotPassword(String email) async {
    try {
      // Make sure the API service is initialized
      if (!_isInitialized) {
        await initialize();
      }

      debugPrint('Requesting password reset for: $email');

      final url = _constructUrl('auth/forgot-password');
      final response = await http
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'email': email}),
          )
          .timeout(connectionTimeout);

      debugPrint('Forgot password response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Store email for reset password
        await storeEmail(email);

        // Store reset token if it's in the response
        if (data['resetToken'] != null) {
          await storeResetToken(data['resetToken']);
          debugPrint('Reset token stored: ${data['resetToken']}');
        }

        return data;
      } else {
        final error = jsonDecode(response.body);
        debugPrint('Forgot password error: ${error['message']}');
        throw Exception(
            error['message'] ?? 'Failed to process forgot password request');
      }
    } on TimeoutException {
      debugPrint('Forgot password timeout');
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      debugPrint('Forgot password error: $e');
      throw Exception(
          'Failed to process forgot password request: ${e.toString()}');
    }
  }

  // Get reset email - method needed by reset_password_screen.dart
  static Future<String?> getResetEmail() async {
    return getEmail();
  }

  // Reset password - updated to match backend parameter name
  static Future<Map<String, dynamic>> resetPassword(
      String email, String newPassword) async {
    try {
      // Make sure the API service is initialized
      if (!_isInitialized) {
        await initialize();
      }

      debugPrint('Resetting password for: $email');

      final url = _constructUrl('auth/reset-password');
      final response = await http
          .post(
            Uri.parse(url),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email,
              'password':
                  newPassword // Changed from 'newPassword' to 'password' to match backend
            }),
          )
          .timeout(connectionTimeout);

      debugPrint('Reset password response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Clear stored email after successful reset
        await clearResetData();

        return data;
      } else {
        final error = jsonDecode(response.body);
        debugPrint('Reset password error: ${error['message']}');
        throw Exception(error['message'] ?? 'Failed to reset password');
      }
    } on TimeoutException {
      debugPrint('Reset password timeout');
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      debugPrint('Reset password error: $e');
      throw Exception('Failed to reset password: ${e.toString()}');
    }
  }

  // Get all patients
  static Future<List<Patient>> getAllPatients() async {
    try {
      // Make sure the API service is initialized
      if (!_isInitialized) {
        await initialize();
      }

      final url = _constructUrl('patients');
      final headers = await _getHeaders();

      debugPrint('Fetching patients from: $url');

      // Check network connectivity first
      final hasNetwork = await NetworkUtils.hasInternetConnection();
      if (!hasNetwork) {
        throw Exception(
            'No internet connection. Please check your network settings and try again.');
      }

      // Check if server is reachable
      final isServerReachable = await NetworkUtils.isServerReachable(serverUrl);
      if (!isServerReachable) {
        throw Exception(
            'Cannot connect to the server. Please check if the server is running.');
      }

      final response = await http
          .get(Uri.parse(url), headers: headers)
          .timeout(connectionTimeout);

      debugPrint('Get all patients response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        debugPrint('Received ${data.length} patients');
        return data.map((json) => Patient.fromJson(json)).toList();
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ??
              'Failed to fetch patients: Status code ${response.statusCode}';
        } catch (e) {
          errorMessage =
              'Failed to fetch patients: Status code ${response.statusCode}';
        }
        debugPrint('Error fetching patients: $errorMessage');
        throw Exception(errorMessage);
      }
    } on SocketException catch (e) {
      debugPrint('Socket exception when fetching patients: $e');
      throw Exception(
          'Network error: Cannot connect to the server. Please check your internet connection.');
    } on TimeoutException catch (e) {
      debugPrint('Timeout exception when fetching patients: $e');
      throw Exception(
          'Connection timeout: The server took too long to respond. Please try again later.');
    } on FormatException catch (e) {
      debugPrint('Format exception when fetching patients: $e');
      throw Exception(
          'Invalid response format from the server. Please try again later.');
    } catch (e) {
      debugPrint('Get all patients error: $e');
      throw Exception(
          'Could not fetch patients. Please try again. Error: ${e.toString()}');
    }
  }

  // Add this method to the ApiService class to ensure proper URL construction
  static String getFullUrl(String? path) {
    if (path == null || path.isEmpty) return '';

    // If the path is already a full URL, return it
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }

    // Handle file:/// URLs - return empty string to avoid errors
    if (path.startsWith('file:///')) {
      return '';
    }

    // If the path is an API endpoint, construct the full URL
    if (path.startsWith('/api/')) {
      return serverUrl + path;
    }

    // Handle paths that start with a slash
    if (path.startsWith('/')) {
      return serverUrl + path;
    }

    // Otherwise, append the path to the server URL
    return '$serverUrl/$path';
  }

  // Add this method to get authenticated URL with token
  static Future<String> getAuthenticatedImageUrl(String url) async {
    final token = await getToken();
    if (token == null) return url;

    // For image URLs, we'll use the Authorization header instead of query parameters
    // So just return the original URL as we'll handle auth in the NetworkImageWithAuth class
    return url;
  }

  // Add this method to ensure proper URL construction for images
  static String getFullImageUrl(String? path, String patientId) {
    if (path == null || path.isEmpty) return '';

    // If the path is already a full URL, return it
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }

    // For patient profile images and ID proofs, construct direct URLs
    if (path.contains('profile_image') || path.contains('photoUrl')) {
      return '$serverUrl/api/patients/$patientId/profile-image';
    }

    if (path.contains('id_proof') || path.contains('idProof')) {
      return '$serverUrl/api/patients/$patientId/id-proof';
    }

    // If the path is an API endpoint, construct the full URL
    if (path.startsWith('/api/')) {
      return serverUrl + path;
    }

    // Handle paths that start with a slash
    if (path.startsWith('/')) {
      return serverUrl + path;
    }

    // Otherwise, append the path to the server URL
    return '$serverUrl/$path';
  }

  // Update the getPatientById method to use the new getFullImageUrl method
  static Future<Patient> getPatientById(String id) async {
    try {
      // Check if the API service is initialized
      if (!_isInitialized) {
        await initialize();
      }

      final url = _constructUrl('patients/$id');
      final headers = await _getHeaders();

      developer.log('Fetching patient data from: $url', name: 'ApiService');

      // Check network connectivity first
      final hasNetwork = await NetworkUtils.hasInternetConnection();
      if (!hasNetwork) {
        throw Exception(
            'No internet connection. Please check your network settings and try again.');
      }

      // Check if server is reachable
      final isServerReachable = await NetworkUtils.isServerReachable(serverUrl);
      if (!isServerReachable) {
        throw Exception(
            'Cannot connect to the server. Please check if the server is running.');
      }

      final response = await http
          .get(Uri.parse(url), headers: headers)
          .timeout(connectionTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        developer.log('Patient data received: ${response.body.length} bytes',
            name: 'ApiService');

        // Add this detailed logging for medical records
        if (data['medicalRecords'] != null) {
          developer.log('Raw medical records from API:', name: 'ApiService');
          for (var record in data['medicalRecords']) {
            developer.log(
                'Record ID: ${record['id']}, Raw visitDate: ${record['visitDate']}',
                name: 'ApiService');

            // Try to parse the date to see if it's valid
            try {
              if (record['visitDate'] != null) {
                final DateTime parsedDate =
                    DateTime.parse(record['visitDate'].toString());
                developer.log('Parsed date: $parsedDate', name: 'ApiService');
              } else {
                developer.log('visitDate is null!', name: 'ApiService');
              }
            } catch (e) {
              developer.log('Error parsing date: $e',
                  name: 'ApiService', error: e);
            }
          }
        }

        // Ensure photoUrl and idProof are full URLs
        if (data['photoUrl'] != null || data['profile_image'] != null) {
          data['photoUrl'] =
              getFullImageUrl(data['photoUrl'] ?? data['profile_image'], id);
          developer.log('Photo URL: ${data['photoUrl']}', name: 'ApiService');
        }

        if (data['idProof'] != null || data['id_proof_image'] != null) {
          data['idProof'] =
              getFullImageUrl(data['idProof'] ?? data['id_proof_image'], id);
          developer.log('ID Proof URL: ${data['idProof']}', name: 'ApiService');
        }

        // Process medical records to ensure lab report URLs are full URLs
        if (data['medicalRecords'] != null) {
          for (var record in data['medicalRecords']) {
            // Add explicit date logging here
            developer.log(
                'Medical record date before processing: ${record['visitDate']}',
                name: 'ApiService');

            // Ensure visitDate is properly formatted
            if (record['visitDate'] != null) {
              try {
                // Parse the date to ensure it's valid
                final DateTime parsedDate =
                    DateTime.parse(record['visitDate'].toString());
                // Convert back to ISO string to ensure consistent format
                record['visitDate'] = parsedDate.toIso8601String();
                developer.log('Processed visitDate: ${record['visitDate']}',
                    name: 'ApiService');
              } catch (e) {
                developer.log('Error parsing visitDate: $e',
                    name: 'ApiService', error: e);
              }
            } else if (record['visit_date'] != null) {
              try {
                String dateStr = record['visit_date'].toString();
                String timeStr = record['visit_time']?.toString() ?? '00:00:00';
                final DateTime parsedDate = DateTime.parse('$dateStr $timeStr');
                record['visitDate'] = parsedDate.toIso8601String();
                developer.log(
                    'Created visitDate from visit_date: ${record['visitDate']}',
                    name: 'ApiService');
              } catch (e) {
                developer.log('Error creating visitDate from visit_date: $e',
                    name: 'ApiService', error: e);
              }
            }

            // Process lab reports if they exist
            if (record['labReports'] != null) {
              for (var report in record['labReports']) {
                if (report['fileUrl'] != null) {
                  report['fileUrl'] = getFullUrl(report['fileUrl']);
                  developer.log('Lab Report URL: ${report['fileUrl']}',
                      name: 'ApiService');
                }
              }
            }

            // Process prescriptions if they exist
            if (record['prescriptions'] != null) {
              for (var prescription in record['prescriptions']) {
                if (prescription['imageUrl'] != null) {
                  prescription['imageUrl'] =
                      getFullUrl(prescription['imageUrl']);
                }

                // Ensure prescription has the same visitDate as the medical record
                if (record['visitDate'] != null) {
                  prescription['visitDate'] = record['visitDate'];
                  developer.log(
                      'Setting prescription visitDate to match record: ${record['visitDate']}',
                      name: 'ApiService');
                }

                // Add medication data if not present but available in database
                if (prescription['medications'] == null &&
                    prescription['medicationName'] != null &&
                    prescription['dosage'] != null) {
                  prescription['medications'] = [
                    {
                      'id': 0,
                      'prescription_id': prescription['id'],
                      'name': prescription['medicationName'],
                      'dosage': prescription['dosage'],
                      'frequency': prescription['frequency'] ?? null,
                      'duration': null
                    }
                  ];
                  developer.log(
                      'Created medications array from prescription data',
                      name: 'ApiService');
                }
              }
            }
          }
        }

        return Patient.fromJson(data);
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ??
              'Failed to fetch patient: Status code ${response.statusCode}';
        } catch (e) {
          errorMessage =
              'Failed to fetch patient: Status code ${response.statusCode}';
        }
        developer.log('Error fetching patient: $errorMessage',
            name: 'ApiService');
        throw Exception(errorMessage);
      }
    } on SocketException catch (e) {
      developer.log('Socket exception when fetching patient: $e',
          name: 'ApiService');
      throw Exception(
          'Network error: Cannot connect to the server. Please check your internet connection.');
    } on TimeoutException catch (e) {
      developer.log('Timeout exception when fetching patient: $e',
          name: 'ApiService');
      throw Exception(
          'Connection timeout: The server took too long to respond. Please try again later.');
    } on FormatException catch (e) {
      developer.log('Format exception when fetching patient: $e',
          name: 'ApiService');
      throw Exception(
          'Invalid response format from the server. Please try again later.');
    } catch (e) {
      developer.log('Get patient by ID error: $e',
          name: 'ApiService', error: e);
      throw Exception('Failed to fetch patient: ${e.toString()}');
    }
  }

  // Create patient
  static Future<Patient> createPatient(Map<String, dynamic> patientData) async {
    try {
      final url = _constructUrl('patients');
      final headers = await _getMultipartHeaders();

      var request = http.MultipartRequest('POST', Uri.parse(url));
      request.headers.addAll(headers);

      // Add text fields
      if (patientData['fullname'] != null) {
        request.fields['fullname'] = patientData['fullname'];
      } else if (patientData['name'] != null) {
        request.fields['fullname'] = patientData['name'];
      }

      if (patientData['age'] != null) {
        request.fields['age'] = patientData['age'].toString();
      }

      if (patientData['gender'] != null) {
        request.fields['gender'] = patientData['gender'];
      }

      if (patientData['phone'] != null) {
        request.fields['phone'] = patientData['phone'];
      } else if (patientData['phoneNumber'] != null) {
        request.fields['phone'] = patientData['phoneNumber'];
      }

      if (patientData['address'] != null) {
        request.fields['address'] = patientData['address'];
      }

      if (patientData['emergency_contact'] != null) {
        request.fields['emergency_contact'] = patientData['emergency_contact'];
      } else if (patientData['emergencyContact'] != null) {
        request.fields['emergency_contact'] = patientData['emergencyContact'];
      }

      if (patientData['blood_group'] != null) {
        request.fields['blood_group'] = patientData['blood_group'];
      } else if (patientData['bloodGroup'] != null) {
        request.fields['blood_group'] = patientData['bloodGroup'];
      }

      // Add files if they exist
      if (patientData['profile_image'] != null &&
          patientData['profile_image'] is File) {
        try {
          final file = patientData['profile_image'] as File;
          if (await file.exists()) {
            request.files.add(await http.MultipartFile.fromPath(
              'profile_image',
              file.path,
            ));
          }
        } catch (e) {
          debugPrint('Error adding profile image: $e');
        }
      } else if (patientData['photoUrl'] != null &&
          patientData['photoUrl'] is File) {
        try {
          final file = patientData['photoUrl'] as File;
          if (await file.exists()) {
            request.files.add(await http.MultipartFile.fromPath(
              'profile_image',
              file.path,
            ));
          }
        } catch (e) {
          debugPrint('Error adding profile image: $e');
        }
      }

      if (patientData['id_proof_image'] != null &&
          patientData['id_proof_image'] is File) {
        try {
          final file = patientData['id_proof_image'] as File;
          if (await file.exists()) {
            request.files.add(await http.MultipartFile.fromPath(
              'id_proof_image',
              file.path,
            ));
          }
        } catch (e) {
          debugPrint('Error adding ID proof image: $e');
        }
      }

      final streamedResponse = await request.send().timeout(connectionTimeout);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);

        // Ensure photoUrl and idProof are full URLs
        if (data['photoUrl'] != null) {
          data['photoUrl'] = _constructFullUrl(data['photoUrl']);
        }

        if (data['idProof'] != null) {
          data['idProof'] = _constructFullUrl(data['idProof']);
        }

        return Patient.fromJson(data);
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ?? 'Failed to create patient';
        } catch (e) {
          errorMessage = 'Failed to create patient: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      debugPrint('Create patient error: $e');
      throw Exception('Failed to create patient: ${e.toString()}');
    }
  }

  // Update patient
  static Future<Patient> updatePatient(
    String id,
    Map<String, dynamic> patientData,
  ) async {
    try {
      final url = _constructUrl('patients/$id');
      final headers = await _getMultipartHeaders();

      var request = http.MultipartRequest('PUT', Uri.parse(url));
      request.headers.addAll(headers);

      // Add text fields
      if (patientData['fullname'] != null) {
        request.fields['fullname'] = patientData['fullname'];
      } else if (patientData['name'] != null) {
        request.fields['fullname'] = patientData['name'];
      }

      if (patientData['age'] != null) {
        request.fields['age'] = patientData['age'].toString();
      }

      if (patientData['gender'] != null) {
        request.fields['gender'] = patientData['gender'];
      }

      if (patientData['phone'] != null) {
        request.fields['phone'] = patientData['phone'];
      } else if (patientData['phoneNumber'] != null) {
        request.fields['phone'] = patientData['phoneNumber'];
      }

      if (patientData['address'] != null) {
        request.fields['address'] = patientData['address'];
      }

      if (patientData['emergency_contact'] != null) {
        request.fields['emergency_contact'] = patientData['emergency_contact'];
      } else if (patientData['emergencyContact'] != null) {
        request.fields['emergency_contact'] = patientData['emergencyContact'];
      }

      if (patientData['blood_group'] != null) {
        request.fields['blood_group'] = patientData['blood_group'];
      } else if (patientData['bloodGroup'] != null) {
        request.fields['blood_group'] = patientData['bloodGroup'];
      }

      // Add files if they exist
      if (patientData['profile_image'] != null &&
          patientData['profile_image'] is File) {
        try {
          final file = patientData['profile_image'] as File;
          if (await file.exists()) {
            request.files.add(await http.MultipartFile.fromPath(
              'profile_image',
              file.path,
            ));
          }
        } catch (e) {
          debugPrint('Error adding profile image: $e');
        }
      } else if (patientData['photoUrl'] != null &&
          patientData['photoUrl'] is File) {
        try {
          final file = patientData['photoUrl'] as File;
          if (await file.exists()) {
            request.files.add(await http.MultipartFile.fromPath(
              'profile_image',
              file.path,
            ));
          }
        } catch (e) {
          debugPrint('Error adding profile image: $e');
        }
      }

      if (patientData['id_proof_image'] != null &&
          patientData['id_proof_image'] is File) {
        try {
          final file = patientData['id_proof_image'] as File;
          if (await file.exists()) {
            request.files.add(await http.MultipartFile.fromPath(
              'id_proof_image',
              file.path,
            ));
          }
        } catch (e) {
          debugPrint('Error adding ID proof image: $e');
        }
      } else if (patientData['idProof'] != null &&
          patientData['idProof'] is File) {
        try {
          final file = patientData['idProof'] as File;
          if (await file.exists()) {
            request.files.add(await http.MultipartFile.fromPath(
              'id_proof_image',
              file.path,
            ));
          }
        } catch (e) {
          debugPrint('Error adding ID proof image: $e');
        }
      }

      final streamedResponse = await request.send().timeout(connectionTimeout);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Ensure photoUrl and idProof are full URLs
        if (data['photoUrl'] != null) {
          data['photoUrl'] = _constructFullUrl(data['photoUrl']);
        }

        if (data['idProof'] != null) {
          data['idProof'] = _constructFullUrl(data['idProof']);
        }

        return Patient.fromJson(data);
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ?? 'Failed to update patient';
        } catch (e) {
          errorMessage = 'Failed to update patient: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      debugPrint('Update patient error: $e');
      throw Exception('Failed to update patient: ${e.toString()}');
    }
  }

  // Delete patient
  static Future<void> deletePatient(String id) async {
    try {
      final url = _constructUrl('patients/$id');
      final headers = await _getHeaders();
      final response = await http
          .delete(Uri.parse(url), headers: headers)
          .timeout(connectionTimeout);

      if (response.statusCode != 200) {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ?? 'Failed to delete patient';
        } catch (e) {
          errorMessage = 'Failed to delete patient: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      debugPrint('Delete patient error: $e');
      throw Exception('Failed to delete patient: ${e.toString()}');
    }
  }

  // Get medical records for a patient
  static Future<List<MedicalRecord>> getMedicalRecords(String patientId) async {
    try {
      // Check if the API service is initialized
      if (!_isInitialized) {
        await initialize();
      }

      // Log the patient ID we're fetching records for
      developer.log('Fetching medical records for patient ID: $patientId',
          name: 'ApiService');

      final url = _constructUrl('visits/patient/$patientId');
      final headers = await _getHeaders();

      developer.log('Fetching medical records from: $url', name: 'ApiService');

      // Check network connectivity first
      final hasNetwork = await NetworkUtils.hasInternetConnection();
      if (!hasNetwork) {
        throw Exception(
            'No internet connection. Please check your network settings and try again.');
      }

      // Check if server is reachable
      final isServerReachable = await NetworkUtils.isServerReachable(serverUrl);
      if (!isServerReachable) {
        throw Exception(
            'Cannot connect to the server. Please check if the server is running.');
      }

      final response = await http
          .get(Uri.parse(url), headers: headers)
          .timeout(connectionTimeout);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        developer.log('Received ${data.length} medical records',
            name: 'ApiService');

        // Process to ensure lab report URLs are full URLs
        for (var record in data) {
          // Add explicit date logging here
          developer.log(
              'Medical record date before processing: ${record['visitDate']}',
              name: 'ApiService');

          // Ensure visitDate is properly formatted
          if (record['visitDate'] != null) {
            try {
              // Parse the date to ensure it's valid
              final DateTime parsedDate =
                  DateTime.parse(record['visitDate'].toString());
              // Convert back to ISO string to ensure consistent format
              record['visitDate'] = parsedDate.toIso8601String();
              developer.log('Processed visitDate: ${record['visitDate']}',
                  name: 'ApiService');
            } catch (e) {
              developer.log('Error parsing visitDate: $e',
                  name: 'ApiService', error: e);
            }
          } else if (record['visit_date'] != null) {
            try {
              String dateStr = record['visit_date'].toString();
              String timeStr = record['visit_time']?.toString() ?? '00:00:00';
              final DateTime parsedDate = DateTime.parse('$dateStr $timeStr');
              record['visitDate'] = parsedDate.toIso8601String();
              developer.log(
                  'Created visitDate from visit_date: ${record['visitDate']}',
                  name: 'ApiService');
            } catch (e) {
              developer.log('Error creating visitDate from visit_date: $e',
                  name: 'ApiService', error: e);
            }
          }

          if (record['labReports'] != null) {
            developer.log(
                'Processing ${record['labReports'].length} lab reports for record ${record['id']}',
                name: 'ApiService');

            for (var report in record['labReports']) {
              if (report['fileUrl'] != null) {
                report['fileUrl'] = _constructFullUrl(report['fileUrl']);
                developer.log('Updated lab report URL: ${report['fileUrl']}',
                    name: 'ApiService');
              }

              // Log if we have base64 data
              if (report['fileData'] != null) {
                developer.log(
                    'Lab report has base64 data of length: ${report['fileData'].toString().length}',
                    name: 'ApiService');
              }
            }
          } else {
            developer.log('No lab reports found for record ${record['id']}',
                name: 'ApiService');
          }
        }

        return data.map((json) => MedicalRecord.fromJson(json)).toList();
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ??
              'Failed to fetch medical records: Status code ${response.statusCode}';
        } catch (e) {
          errorMessage =
              'Failed to fetch medical records: Status code ${response.statusCode}';
        }
        developer.log('Error fetching medical records: $errorMessage',
            name: 'ApiService');
        throw Exception(errorMessage);
      }
    } on SocketException catch (e) {
      developer.log('Socket exception when fetching medical records: $e',
          name: 'ApiService');
      throw Exception(
          'Network error: Cannot connect to the server. Please check your internet connection.');
    } on TimeoutException catch (e) {
      developer.log('Timeout exception when fetching medical records: $e',
          name: 'ApiService');
      throw Exception(
          'Connection timeout: The server took too long to respond. Please try again later.');
    } on FormatException catch (e) {
      developer.log('Format exception when fetching medical records: $e',
          name: 'ApiService');
      throw Exception(
          'Invalid response format from the server. Please try again later.');
    } catch (e) {
      developer.log('Get medical records error: $e', name: 'ApiService');
      throw Exception('Failed to fetch medical records: ${e.toString()}');
    }
  }

  // Create visit with vitals
  static Future<Map<String, dynamic>> createVisit(
      Map<String, dynamic> visitData) async {
    try {
      // Make sure the API service is initialized
      if (!_isInitialized) {
        await initialize();
      }

      developer.log('Creating visit with data: ${visitData.keys}',
          name: 'ApiService');

      final url = _constructUrl('visits');
      final headers = await _getHeaders();

      // Log the request details
      developer.log('Sending POST request to: $url', name: 'ApiService');
      developer.log('Request headers: $headers', name: 'ApiService');
      developer.log('Request body: ${jsonEncode(visitData)}',
          name: 'ApiService');

      final response = await http
          .post(
            Uri.parse(url),
            headers: headers,
            body: jsonEncode(visitData),
          )
          .timeout(connectionTimeout);

      developer.log('Response status code: ${response.statusCode}',
          name: 'ApiService');
      developer.log('Response body: ${response.body}', name: 'ApiService');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final responseData = jsonDecode(response.body);

        // Ensure we have a visit_id in the response
        if (responseData['visit_id'] == null && responseData['id'] != null) {
          responseData['visit_id'] = responseData['id'];
        }

        // If the API doesn't return a visit_id, add it from the message if possible
        if (responseData['visit_id'] == null) {
          if (responseData['message'] != null &&
              responseData['message'].contains('Visit created successfully')) {
            // Try to extract visit_id from the patient_id if available
            responseData['visit_id'] = visitData['patient_id'].toString();
          }
        }

        return responseData;
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ??
              'Failed to create visit: ${response.statusCode}';
        } catch (e) {
          errorMessage = 'Failed to create visit: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      developer.log('Error creating visit',
          name: 'ApiService', error: e.toString());
      throw Exception('Error creating visit: $e');
    }
  }

  // Get prescriptions for a patient
  static Future<List<Prescription>> getPrescriptions(String patientId) async {
    try {
      final url = _constructUrl('prescriptions/patient/$patientId');
      final headers = await _getHeaders();

      developer.log('Fetching prescriptions from: $url', name: 'ApiService');

      final response = await http
          .get(Uri.parse(url), headers: headers)
          .timeout(connectionTimeout);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        developer.log('Received ${data.length} prescriptions',
            name: 'ApiService');

        // Process to ensure image URLs are full URLs and log date information
        for (var prescription in data) {
          if (prescription['imageUrl'] != null) {
            prescription['imageUrl'] =
                _constructFullUrl(prescription['imageUrl']);
          }

          // Log date information for debugging
          if (prescription['visitDate'] != null) {
            developer.log(
                'Prescription ${prescription['id']} has visit date: ${prescription['visitDate']}',
                name: 'ApiService');
          } else if (prescription['createdAt'] != null) {
            developer.log(
                'Prescription ${prescription['id']} has created date: ${prescription['createdAt']} but no visit date',
                name: 'ApiService');
          } else {
            developer.log(
                'Prescription ${prescription['id']} has no date information',
                name: 'ApiService');
          }
        }

        return data.map((json) => Prescription.fromJson(json)).toList();
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ?? 'Failed to fetch prescriptions';
        } catch (e) {
          errorMessage =
              'Failed to fetch prescriptions: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      developer.log('Get prescriptions error: $e',
          name: 'ApiService', error: e);
      throw Exception('Failed to fetch prescriptions: ${e.toString()}');
    }
  }

  // Get today's patients
  static Future<List<Patient>> getTodayPatients() async {
    try {
      // Make sure the API service is initialized
      if (!_isInitialized) {
        await initialize();
      }

      final headers = await _getHeaders();

      // Get today's date in YYYY-MM-DD format
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      developer.log('Fetching patients for today: $today', name: 'ApiService');

      final response = await http
          .get(
            Uri.parse('$baseUrl/patients/today?date=$today'),
            headers: headers,
          )
          .timeout(connectionTimeout);

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);
        developer.log('Received ${data.length} patients for today',
            name: 'ApiService');

        // Convert to list of Patient objects
        List<Patient> patients = data.map((patientJson) {
          // Parse created_at date safely
          DateTime? createdAt;
          try {
            if (patientJson['created_at'] != null) {
              createdAt = DateTime.parse(patientJson['created_at']);
            }
          } catch (e) {
            debugPrint('Error parsing date: $e');
            // Use current date as fallback
            createdAt = DateTime.now();
          }

          final patientId = patientJson['id'].toString();

          return Patient(
            id: patientId,
            name: patientJson['fullname'] ?? '',
            age: patientJson['age'] != null
                ? int.tryParse(patientJson['age'].toString()) ?? 0
                : 0,
            gender: patientJson['gender'] ?? 'Other',
            phoneNumber: patientJson['phone'] ?? '',
            address: patientJson['address'] ?? '',
            emergencyContact: patientJson['emergency_contact'],
            photoUrl: patientJson['profile_image'] != null
                ? getFullImageUrl('profile_image', patientId)
                : null,
            idProof: patientJson['id_proof_image'] != null
                ? getFullImageUrl('id_proof', patientId)
                : null,
            createdAt: createdAt,
            bloodGroup: patientJson['blood_group'],
          );
        }).toList();
        return patients;
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ?? 'Failed to load today\'s patients';
        } catch (e) {
          errorMessage =
              'Failed to load today\'s patients: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on SocketException {
      throw Exception('Connection error: Cannot reach the server.');
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      debugPrint('Get today patients error: $e');
      throw Exception('Error: ${e.toString()}');
    }
  }

  // Search patients
  static Future<List<Patient>> searchPatients(String query) async {
    try {
      final headers = await _getHeaders();
      final response = await http
          .get(
            Uri.parse('$baseUrl/patients/search?query=$query'),
            headers: headers,
          )
          .timeout(connectionTimeout);

      if (response.statusCode == 200) {
        List<dynamic> data = jsonDecode(response.body);

        // Convert to list of Patient objects
        List<Patient> patients = data.map((patientJson) {
          return Patient(
            id: patientJson['id'].toString(),
            name: patientJson['fullname'],
            age: patientJson['age'] ?? 0,
            gender: patientJson['gender'] ?? 'Other',
            phoneNumber: patientJson['phone'] ?? '',
            address: patientJson['address'] ?? '',
            emergencyContact: patientJson['emergency_contact'],
            photoUrl: patientJson['profile_image'] != null
                ? _constructFullUrl(
                    '/api/patients/${patientJson['id']}/profile-image')
                : null,
            idProof: patientJson['id_proof_image'] != null
                ? _constructFullUrl(
                    '/api/patients/${patientJson['id']}/id-proof')
                : null,
            createdAt: DateTime.parse(patientJson['created_at']),
            bloodGroup: patientJson['blood_group'],
          );
        }).toList();
        return patients;
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ?? 'Failed to search patients';
        } catch (e) {
          errorMessage = 'Failed to search patients: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on SocketException {
      throw Exception('Connection error: Cannot reach the server.');
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      debugPrint('Search patients error: $e');
      throw Exception('Error: ${e.toString()}');
    }
  }

  // Get nurse profile
  static Future<Map<String, dynamic>> getNurseProfile() async {
    try {
      final headers = await _getHeaders();
      final response = await http
          .get(
            Uri.parse('$baseUrl/nurses/profile'),
            headers: headers,
          )
          .timeout(connectionTimeout);

      if (response.statusCode == 200) {
        final nurseJson = jsonDecode(response.body);

        // Store nurse info in memory
        String? photoUrl;
        if (nurseJson['photoUrl'] != null &&
            nurseJson['photoUrl'].toString().isNotEmpty) {
          photoUrl = getFullUrl(nurseJson['photoUrl']);
        }

        await storeNurseInfo(
            nurseJson['name'] ?? '', nurseJson['isAdmin'] ?? false, photoUrl);

        // Format response
        return {
          'id': nurseJson['id'] ?? '',
          'name': nurseJson['name'] ?? '',
          'email': nurseJson['email'] ?? '',
          'phoneNumber': nurseJson['phoneNumber'] ?? nurseJson['phone'] ?? '',
          'experience': nurseJson['experience'] ?? '',
          'address': nurseJson['address'] ?? '',
          'emergencyContact': nurseJson['emergencyContact'] ??
              nurseJson['emergency_contact'] ??
              '',
          'nurseId': nurseJson['nurseId'] ?? '',
          'photoUrl': photoUrl,
          'isAdmin': nurseJson['isAdmin'] ?? false,
        };
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ?? 'Failed to load nurse profile';
        } catch (e) {
          errorMessage = 'Failed to load nurse profile: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on SocketException {
      throw Exception('Connection error: Cannot reach the server.');
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      debugPrint('Get nurse profile error: $e');
      throw Exception('Error: ${e.toString()}');
    }
  }

  // Update nurse profile
  static Future<Map<String, dynamic>> updateNurseProfile(
      Map<String, dynamic> nurseData,
      {File? profileImage}) async {
    try {
      final headers = await _getMultipartHeaders();

      // Create multipart request
      var request =
          http.MultipartRequest('PUT', Uri.parse('$baseUrl/nurses/profile'));
      request.headers.addAll(headers);

      // Add text fields
      request.fields['name'] = nurseData['name'] ?? '';

      if (nurseData['phone'] != null) {
        request.fields['phone'] = nurseData['phone'];
      } else if (nurseData['phoneNumber'] != null) {
        request.fields['phone'] = nurseData['phoneNumber'];
      }

      if (nurseData['experience'] != null) {
        request.fields['experience'] = nurseData['experience'];
      }

      if (nurseData['address'] != null) {
        request.fields['address'] = nurseData['address'];
      }

      if (nurseData['emergency_contact'] != null) {
        request.fields['emergency_contact'] = nurseData['emergency_contact'];
      } else if (nurseData['emergencyContact'] != null) {
        request.fields['emergency_contact'] = nurseData['emergencyContact'];
      }

      // Add password update if provided
      if (nurseData['current_password'] != null &&
          nurseData['new_password'] != null) {
        request.fields['current_password'] = nurseData['current_password'];
        request.fields['new_password'] = nurseData['new_password'];
      }

      // Add profile image if it exists and is new (not URL)
      if (nurseData['photoUrl'] != null && nurseData['photoUrl'] is File) {
        try {
          final file = nurseData['photoUrl'] as File;
          if (await file.exists()) {
            request.files.add(await http.MultipartFile.fromPath(
              'nurse_image',
              file.path,
            ));
          }
        } catch (e) {
          debugPrint('Error adding profile image: $e');
        }
      } else if (profileImage != null) {
        try {
          if (await profileImage.exists()) {
            request.files.add(await http.MultipartFile.fromPath(
              'nurse_image',
              profileImage.path,
            ));
          }
        } catch (e) {
          debugPrint('Error adding profile image: $e');
        }
      }

      // Send request with timeout
      var streamedResponse = await request.send().timeout(connectionTimeout);
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final nurseJson = jsonDecode(response.body);

        // Format response
        return {
          'id': nurseJson['id'] ?? '',
          'name': nurseJson['name'] ?? '',
          'email': nurseJson['email'] ?? '',
          'phoneNumber': nurseJson['phoneNumber'] ?? '',
          'experience': nurseJson['experience'] ?? '',
          'address': nurseJson['address'] ?? '',
          'emergencyContact': nurseJson['emergencyContact'] ?? '',
          'nurseId': nurseJson['nurseId'] ?? '',
          'photoUrl': _constructFullUrl(nurseJson['photoUrl']),
        };
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ?? 'Failed to update nurse profile';
        } catch (e) {
          errorMessage =
              'Failed to update nurse profile: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on SocketException {
      throw Exception('Connection error: Cannot reach the server.');
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      debugPrint('Update nurse profile error: $e');
      throw Exception('Error: ${e.toString()}');
    }
  }

  // Change password
  static Future<void> changePassword(
      String currentPassword, String newPassword) async {
    try {
      final token = await getToken();

      if (token == null) {
        throw Exception('Not authenticated');
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/change-password'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'currentPassword': currentPassword,
              'newPassword': newPassword,
            }),
          )
          .timeout(connectionTimeout);

      if (response.statusCode != 200) {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ?? 'Failed to change password';
        } catch (e) {
          errorMessage = 'Failed to change password: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      debugPrint('Change password error: $e');
      throw Exception('Failed to change password: ${e.toString()}');
    }
  }

  // Helper methods
  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    try {
      return double.parse(value.toString());
    } catch (e) {
      return 0.0;
    }
  }

  static int _parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toInt();
    try {
      return int.parse(value.toString());
    } catch (e) {
      return 0;
    }
  }

  // Upload lab report
  static Future<Map<String, dynamic>> uploadLabReport(
      int visitId, File file, String reportName) async {
    try {
      // Make sure the API service is initialized
      if (!_isInitialized) {
        await initialize();
      }

      final token = await getToken();
      final url = _constructUrl('visits/$visitId/lab-reports');

      developer.log('Uploading lab report to: $url', name: 'ApiService');
      developer.log('File path: ${file.path}', name: 'ApiService');
      developer.log('Report name: $reportName', name: 'ApiService');

      // Create multipart request
      final request = http.MultipartRequest('POST', Uri.parse(url));

      // Add authorization header
      request.headers['Authorization'] = 'Bearer $token';

      // Add file
      final fileStream = http.ByteStream(file.openRead());
      final fileLength = await file.length();

      // Determine mime type
      final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';

      developer.log('File mime type: $mimeType', name: 'ApiService');
      developer.log('File size: $fileLength bytes', name: 'ApiService');

      final multipartFile = http.MultipartFile(
        'file',
        fileStream,
        fileLength,
        filename: file.path.split('/').last,
        contentType: MediaType.parse(mimeType),
      );

      request.files.add(multipartFile);

      // Add report name
      request.fields['name'] = reportName;

      // Send request
      final streamedResponse = await request.send().timeout(connectionTimeout);
      final response = await http.Response.fromStream(streamedResponse);

      developer.log('Upload response status: ${response.statusCode}',
          name: 'ApiService');
      developer.log('Upload response body: ${response.body}',
          name: 'ApiService');

      // Check response
      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = jsonDecode(response.body);

        // Ensure fileUrl is a full URL
        if (responseData['fileUrl'] != null) {
          responseData['fileUrl'] = _constructFullUrl(responseData['fileUrl']);
        }

        return responseData;
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ??
              'Failed to upload lab report: ${response.statusCode}';
        } catch (e) {
          errorMessage = 'Failed to upload lab report: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      developer.log('Error uploading lab report',
          name: 'ApiService', error: e.toString());
      throw Exception('Error uploading lab report: $e');
    }
  }

  // Get lab reports for a visit
  static Future<List<LabReport>> getLabReports(int visitId) async {
    try {
      final url = _constructUrl('visits/$visitId/lab-reports');
      final headers = await _getHeaders();

      developer.log('Fetching lab reports from: $url', name: 'ApiService');

      final response = await http
          .get(Uri.parse(url), headers: headers)
          .timeout(connectionTimeout);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        developer.log('Received ${data.length} lab reports',
            name: 'ApiService');

        // Process to ensure file URLs are full URLs
        for (var report in data) {
          if (report['fileUrl'] != null) {
            report['fileUrl'] = _constructFullUrl(report['fileUrl']);
            developer.log('Updated lab report URL: ${report['fileUrl']}',
                name: 'ApiService');
          }
        }

        return data.map((json) => LabReport.fromJson(json)).toList();
      } else {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ?? 'Failed to fetch lab reports';
        } catch (e) {
          errorMessage = 'Failed to fetch lab reports: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      developer.log('Get lab reports error: $e',
          name: 'ApiService', error: e.toString());
      throw Exception('Failed to fetch lab reports: ${e.toString()}');
    }
  }

  // Delete lab report
  static Future<void> deleteLabReport(int visitId, String reportId) async {
    try {
      final url = _constructUrl('visits/$visitId/lab-reports/$reportId');
      final headers = await _getHeaders();

      developer.log('Deleting lab report: $url', name: 'ApiService');

      final response = await http
          .delete(Uri.parse(url), headers: headers)
          .timeout(connectionTimeout);

      if (response.statusCode != 200 && response.statusCode != 204) {
        String errorMessage;
        try {
          final error = jsonDecode(response.body);
          errorMessage = error['message'] ?? 'Failed to delete lab report';
        } catch (e) {
          errorMessage = 'Failed to delete lab report: ${response.statusCode}';
        }
        throw Exception(errorMessage);
      }
    } on TimeoutException {
      throw Exception(
          'Connection timeout: The server took too long to respond.');
    } catch (e) {
      developer.log('Delete lab report error: $e',
          name: 'ApiService', error: e.toString());
      throw Exception('Failed to delete lab report: ${e.toString()}');
    }
  }
}
