import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class NetworkUtils {
  // Check if the device has internet connectivity
  static Future<bool> hasInternetConnection() async {
    try {
      // Try to connect to a reliable host
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 5));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } on SocketException catch (_) {
      return false;
    } on TimeoutException catch (_) {
      return false;
    } catch (e) {
      debugPrint('Error checking internet connection: $e');
      return false;
    }
  }

  // Check if a specific server is reachable
  static Future<bool> isServerReachable(String url) async {
    try {
      debugPrint('Testing server connectivity at: $url');
      final client = http.Client();

      try {
        final response = await client.get(Uri.parse(url)).timeout(
          const Duration(seconds: 5),
          onTimeout: () {
            throw TimeoutException('Server connectivity check timed out');
          },
        );

        debugPrint('Server connectivity check result: ${response.statusCode}');
        return response.statusCode < 500;
      } finally {
        client.close();
      }
    } on SocketException catch (e) {
      debugPrint('Server connectivity check failed (SocketException): $e');
      return false;
    } on TimeoutException catch (e) {
      debugPrint('Server connectivity check failed (TimeoutException): $e');
      return false;
    } catch (e) {
      debugPrint('Server connectivity check failed (Other): $e');
      return false;
    }
  }

  // Get a detailed network error message
  static String getNetworkErrorMessage(dynamic error) {
    if (error is SocketException) {
      return 'Cannot connect to the server. Please check your internet connection.';
    } else if (error is TimeoutException) {
      return 'Connection timed out. The server took too long to respond.';
    } else if (error is HttpException) {
      return 'HTTP error occurred. Please try again later.';
    } else if (error is FormatException) {
      return 'Invalid response format from the server.';
    } else {
      return 'Network error: ${error.toString()}';
    }
  }
}
