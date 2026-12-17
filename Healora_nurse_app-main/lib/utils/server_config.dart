import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:healora/services/storage_service.dart'; // Assuming healora is your project name

class ServerConfig {
  // Default server configurations for different environments
  static const Map<String, String> _defaultConfigs = {
    'android_emulator': 'http://10.0.2.2:3000',
    'ios_simulator': 'http://localhost:3000',
    'physical_device': 'http://192.168.235.96:3000', // UPDATED IP
    'web': 'http://localhost:3000',
    'windows': 'http://localhost:3000',
  };

  // Common ports to try
  static const List<String> _commonPorts = ['3000', '5000', '8000', '8080'];

  // Storage keys
  static const String _serverUrlKey = 'server_url';
  static const String _serverDiscoveryAttemptedKey =
      'server_discovery_attempted';

  // Get the stored server URL
  static Future<String?> getServerUrl() async {
    try {
      return await StorageService.getString(_serverUrlKey);
    } catch (e) {
      debugPrint('Error getting server URL: $e');
      return null;
    }
  }

  // Store the server URL
  static Future<void> saveServerUrl(String url) async {
    try {
      await StorageService.setString(_serverUrlKey, url);
      debugPrint('Saved server URL: $url');
    } catch (e) {
      debugPrint('Error saving server URL: $e');
    }
  }

  // Mark that server discovery has been attempted
  static Future<void> markDiscoveryAttempted() async {
    try {
      await StorageService.setBool(_serverDiscoveryAttemptedKey, true);
    } catch (e) {
      debugPrint('Error marking discovery attempted: $e');
    }
  }

  // Check if server discovery has been attempted
  static Future<bool> hasDiscoveryBeenAttempted() async {
    try {
      return await StorageService.getBool(_serverDiscoveryAttemptedKey) ??
          false;
    } catch (e) {
      debugPrint('Error checking if discovery attempted: $e');
      return false;
    }
  }

  // Get the base URL for the current environment
  static Future<String> getBaseUrl() async {
    // First, try to get a previously saved/discovered URL
    final storedUrl = await getServerUrl();
    if (storedUrl != null && storedUrl.isNotEmpty) {
      bool isOnPhysicalDevice =
          !kIsWeb && (Platform.isAndroid || Platform.isIOS);
      if (isOnPhysicalDevice &&
          storedUrl == _defaultConfigs['android_emulator']) {
        debugPrint(
          'Stored URL is emulator URL, but on physical device. Ignoring.',
        );
      } else {
        debugPrint('Using stored/discovered server URL: $storedUrl');
        return storedUrl;
      }
    }

    if (!kIsWeb && Platform.isAndroid) {
      debugPrint(
        'Platform is Android (non-web). Prioritizing physical_device config or auto-discovery.',
      );
      return _defaultConfigs['physical_device']!;
    } else if (!kIsWeb && Platform.isIOS) {
      return _defaultConfigs['ios_simulator']!;
    } else if (kIsWeb) {
      return _defaultConfigs['web']!;
    } else if (Platform.isWindows) {
      return _defaultConfigs['windows']!;
    }

    debugPrint(
      'Falling back to default android_emulator URL, auto-discovery should correct this if needed.',
    );
    return _defaultConfigs['android_emulator']!;
  }

  // Get the API URL
  static Future<String> getApiUrl() async {
    final baseUrl = await getBaseUrl();
    return '$baseUrl/api';
  }

  // Test if a server is reachable
  static Future<bool> isServerReachable(String url, {Duration? timeout}) async {
    timeout ??= const Duration(
      seconds: 5,
    ); // Reduced timeout for faster testing
    debugPrint(
      'Testing server connectivity at: $url with timeout: ${timeout.inSeconds}s',
    );

    try {
      final client = http.Client();
      // Ensure the URL for the root path for testing is just the base URL (e.g., http://IP:PORT/)
      // The backend server.js has a GET "/" route.
      final testUrl = Uri.parse(url).replace(path: '/').toString();
      debugPrint('Actual test URL for reachability: $testUrl');

      try {
        final response = await client.get(Uri.parse(testUrl)).timeout(
          // Test root path
          timeout,
          onTimeout: () {
            throw TimeoutException(
              'Server connectivity check timed out after ${timeout?.inSeconds} seconds for $testUrl',
            );
          },
        );

        debugPrint(
          'Server connectivity check to $testUrl result: ${response.statusCode}',
        );
        // Check for 200 OK from the root path.
        // The backend's "/" route sends: res.json({ message: "Welcome to Healora Healthcare API" })
        // which results in a 200 status code.
        return response.statusCode == 200;
      } finally {
        client.close();
      }
    } catch (e) {
      debugPrint('Server connectivity check to $url failed: $e');
      return false;
    }
  }

  // Auto-discover the server URL by trying different configurations
  static Future<String?> autoDiscoverServer() async {
    debugPrint('Starting server auto-discovery...');

    // Current correct IP based on ipconfig
    final currentCorrectIp = 'http://192.168.26.96:3000';

    // 1. Try the current correct IP first
    debugPrint('Trying current correct IP: $currentCorrectIp');
    if (await isServerReachable(currentCorrectIp)) {
      debugPrint('Current correct IP is reachable: $currentCorrectIp');
      await saveServerUrl(currentCorrectIp);
      return currentCorrectIp;
    }

    // 2. Try the stored URL (if any and different from currentCorrectIp)
    final storedUrl = await getServerUrl();
    if (storedUrl != null &&
        storedUrl.isNotEmpty &&
        storedUrl != currentCorrectIp) {
      debugPrint('Trying stored server URL: $storedUrl');
      if (await isServerReachable(storedUrl)) {
        debugPrint('Stored server URL is reachable: $storedUrl');
        // No need to save again if it's already stored and working
        return storedUrl;
      }
    }

    // 3. Try default physical device config (which is now the currentCorrectIp)
    // This is somewhat redundant given step 1, but good for consistency if _defaultConfigs is used elsewhere.
    final physicalDeviceUrl = _defaultConfigs['physical_device']!;
    if (physicalDeviceUrl != currentCorrectIp) {
      // Only try if different from what we already tried
      debugPrint('Trying default physical device URL: $physicalDeviceUrl');
      if (await isServerReachable(physicalDeviceUrl)) {
        debugPrint(
          'Default physical device URL is reachable: $physicalDeviceUrl',
        );
        await saveServerUrl(physicalDeviceUrl);
        return physicalDeviceUrl;
      }
    }

    // 4. Try Android emulator IP (only if running on Android and not web)
    if (!kIsWeb && Platform.isAndroid) {
      final emulatorUrl = _defaultConfigs['android_emulator']!;
      debugPrint('Trying Android emulator URL: $emulatorUrl');
      if (await isServerReachable(emulatorUrl)) {
        debugPrint('Android emulator URL is reachable: $emulatorUrl');
        await saveServerUrl(emulatorUrl);
        return emulatorUrl;
      }
    }

    // 5. Try localhost (useful for web/desktop, less so for physical device to separate machine)
    final localUrl = 'http://localhost:3000';
    debugPrint('Trying localhost URL: $localUrl');
    if (await isServerReachable(localUrl)) {
      debugPrint('Localhost is reachable: $localUrl');
      await saveServerUrl(localUrl); // Might be useful for web/desktop builds
      return localUrl;
    }

    // Mark that we've attempted discovery
    await markDiscoveryAttempted();

    // Fallback: If nothing else worked, suggest the currentCorrectIp as the most likely candidate
    // and save it so that ApiService.initialize() can pick it up.
    debugPrint(
      'Auto-discovery failed to find a reachable server through common checks. Falling back to current known IP: $currentCorrectIp and saving it.',
    );
    await saveServerUrl(currentCorrectIp);
    return currentCorrectIp;
  }
}
