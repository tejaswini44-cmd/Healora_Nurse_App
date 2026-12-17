import 'dart:convert';
import 'package:flutter/foundation.dart';

/// A storage service that handles platform differences and provides fallbacks
class StorageService {
  // In-memory storage as fallback
  static final Map<String, dynamic> _memoryStorage = {};

  // Flag to track if shared_preferences is available
  static bool _sharedPrefsAvailable = false;

  /// Initialize the storage service
  static Future<void> initialize() async {
    try {
      // We'll just set this to false for now to avoid the plugin exception
      _sharedPrefsAvailable = false;
      debugPrint('Using in-memory storage instead of SharedPreferences');
    } catch (e) {
      _sharedPrefsAvailable = false;
      debugPrint(
          'SharedPreferences not available, using in-memory storage: $e');
    }
  }

  /// Get a string value
  static Future<String?> getString(String key) async {
    try {
      if (_sharedPrefsAvailable) {
        // This code won't execute since we set _sharedPrefsAvailable to false
        // But we keep it for future use when the issue is fixed
        return null;
      }
    } catch (e) {
      debugPrint('Error getting string from SharedPreferences: $e');
    }

    // Fallback to memory storage
    return _memoryStorage[key] as String?;
  }

  /// Set a string value
  static Future<bool> setString(String key, String value) async {
    try {
      if (_sharedPrefsAvailable) {
        // This code won't execute since we set _sharedPrefsAvailable to false
        // But we keep it for future use when the issue is fixed
        return false;
      }
    } catch (e) {
      debugPrint('Error setting string in SharedPreferences: $e');
    }

    // Fallback to memory storage
    _memoryStorage[key] = value;
    return true;
  }

  /// Get a boolean value
  static Future<bool?> getBool(String key) async {
    try {
      if (_sharedPrefsAvailable) {
        // This code won't execute since we set _sharedPrefsAvailable to false
        // But we keep it for future use when the issue is fixed
        return null;
      }
    } catch (e) {
      debugPrint('Error getting bool from SharedPreferences: $e');
    }

    // Fallback to memory storage
    return _memoryStorage[key] as bool?;
  }

  /// Set a boolean value
  static Future<bool> setBool(String key, bool value) async {
    try {
      if (_sharedPrefsAvailable) {
        // This code won't execute since we set _sharedPrefsAvailable to false
        // But we keep it for future use when the issue is fixed
        return false;
      }
    } catch (e) {
      debugPrint('Error setting bool in SharedPreferences: $e');
    }

    // Fallback to memory storage
    _memoryStorage[key] = value;
    return true;
  }

  /// Remove a value
  static Future<bool> remove(String key) async {
    try {
      if (_sharedPrefsAvailable) {
        // This code won't execute since we set _sharedPrefsAvailable to false
        // But we keep it for future use when the issue is fixed
        return false;
      }
    } catch (e) {
      debugPrint('Error removing key from SharedPreferences: $e');
    }

    // Also remove from memory storage
    _memoryStorage.remove(key);
    return true;
  }

  /// Clear all values
  static Future<bool> clear() async {
    try {
      if (_sharedPrefsAvailable) {
        // This code won't execute since we set _sharedPrefsAvailable to false
        // But we keep it for future use when the issue is fixed
        return false;
      }
    } catch (e) {
      debugPrint('Error clearing SharedPreferences: $e');
    }

    // Also clear memory storage
    _memoryStorage.clear();
    return true;
  }
}
