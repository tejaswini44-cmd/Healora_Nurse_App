import 'package:flutter/material.dart';
import 'package:healora/screens/splash_screen.dart';
import 'package:healora/utils/theme.dart';
import 'package:healora/services/api_service.dart';
import 'package:healora/services/storage_service.dart';
import 'dart:developer' as developer;

void main() async {
  // Ensure Flutter is initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize storage service first
  await StorageService.initialize();
  developer.log('Storage service initialized', name: 'main');

  // Initialize API service
  try {
    await ApiService.initialize();
    developer.log('API Service initialized successfully', name: 'main');
  } catch (e) {
    developer.log('Failed to initialize API Service: $e',
        name: 'main', error: e);
  }

  // Load theme preference
  bool isDarkMode = false;
  try {
    final savedTheme = await StorageService.getBool('isDarkMode');
    isDarkMode = savedTheme ?? false;
  } catch (e) {
    developer.log('Failed to load theme preference: $e',
        name: 'main', error: e);
    // Default to light mode if storage fails
  }

  runApp(MyApp(initialDarkMode: isDarkMode));
}

class MyApp extends StatefulWidget {
  final bool initialDarkMode;

  const MyApp({
    super.key,
    required this.initialDarkMode,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialDarkMode ? ThemeMode.dark : ThemeMode.light;
  }

  void toggleThemeMode() async {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });

    // Save theme preference
    await StorageService.setBool('isDarkMode', _themeMode == ThemeMode.dark);

    developer.log(
        'Theme changed to: ${_themeMode == ThemeMode.dark ? "dark" : "light"}',
        name: 'MyApp');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Healora',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      home: SplashScreen(
        toggleThemeMode: toggleThemeMode,
        currentThemeMode: _themeMode,
      ),
    );
  }
}
