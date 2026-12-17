import 'dart:convert';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import '../services/api_service.dart';

/// A utility class for debugging API service issues
class ApiServiceDebug {
  /// Log the current authentication state
  static Future<void> logAuthState() async {
    try {
      // Get token directly from ApiService
      final token = await ApiService.getToken();

      developer.log('=== AUTH STATE DEBUG ===', name: 'ApiServiceDebug');
      developer.log('Token exists: ${token != null}', name: 'ApiServiceDebug');

      if (token != null) {
        developer.log('Token length: ${token.length}', name: 'ApiServiceDebug');

        // Try to decode JWT to check if it's valid
        try {
          final parts = token.split('.');
          if (parts.length == 3) {
            final payload = parts[1];
            final normalized = base64Url.normalize(payload);
            final decoded = utf8.decode(base64Url.decode(normalized));
            final Map<String, dynamic> tokenData = jsonDecode(decoded);

            developer.log('Token payload: $tokenData', name: 'ApiServiceDebug');

            // Check expiration
            if (tokenData['exp'] != null) {
              final expiration =
                  DateTime.fromMillisecondsSinceEpoch(tokenData['exp'] * 1000);
              final now = DateTime.now();
              developer.log('Token expires: $expiration',
                  name: 'ApiServiceDebug');
              developer.log('Token expired: ${now.isAfter(expiration)}',
                  name: 'ApiServiceDebug');
            }
          } else {
            developer.log('Invalid JWT format', name: 'ApiServiceDebug');
          }
        } catch (e) {
          developer.log('Error decoding token: $e', name: 'ApiServiceDebug');
        }
      }

      // Get nurse info
      final nurseInfo = await ApiService.getNurseInfo();
      developer.log('Nurse info: $nurseInfo', name: 'ApiServiceDebug');

      developer.log('=== END AUTH STATE DEBUG ===', name: 'ApiServiceDebug');
    } catch (e) {
      developer.log('Error in logAuthState: $e',
          name: 'ApiServiceDebug', error: e);
    }
  }

  /// Log API request details
  static void logApiRequest(String url, Map<String, String> headers,
      {String? body}) {
    developer.log('=== API REQUEST DEBUG ===', name: 'ApiServiceDebug');
    developer.log('URL: $url', name: 'ApiServiceDebug');
    developer.log('Headers: $headers', name: 'ApiServiceDebug');
    if (body != null) {
      developer.log('Body: $body', name: 'ApiServiceDebug');
    }
    developer.log('=== END API REQUEST DEBUG ===', name: 'ApiServiceDebug');
  }

  /// Log API response details
  static void logApiResponse(int statusCode, String body) {
    developer.log('=== API RESPONSE DEBUG ===', name: 'ApiServiceDebug');
    developer.log('Status code: $statusCode', name: 'ApiServiceDebug');
    developer.log('Body: $body', name: 'ApiServiceDebug');
    developer.log('=== END API RESPONSE DEBUG ===', name: 'ApiServiceDebug');
  }
}
