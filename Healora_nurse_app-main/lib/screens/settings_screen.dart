import 'package:flutter/material.dart';
import 'package:healora/screens/login_screen.dart';
import 'package:healora/utils/theme.dart';

class SettingsScreen extends StatefulWidget {
  final Function toggleThemeMode;
  final ThemeMode currentThemeMode;

  const SettingsScreen({
    super.key,
    required this.toggleThemeMode,
    required this.currentThemeMode,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> with SingleTickerProviderStateMixin {
  late bool _isDarkMode;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    // Initialize dark mode state based on current theme
    _isDarkMode = widget.currentThemeMode == ThemeMode.dark;
    
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    
    // Set initial animation state
    if (_isDarkMode) {
      _animationController.value = 1.0;
    } else {
      _animationController.value = 0.0;
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _toggleDarkMode(bool value) {
    setState(() {
      _isDarkMode = value;
      if (value) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
    
    // Call the parent's toggle function to actually change the theme
    widget.toggleThemeMode();
  }

  void _showNurseProfile() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        contentPadding: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        content: SizedBox(
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 100,
                decoration: const BoxDecoration(
                  color: AppTheme.primaryColor,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: const Center(
                  child: Text(
                    "Nurse Profile",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const CircleAvatar(
                radius: 50,
                backgroundColor: Colors.white,
                backgroundImage: NetworkImage('https://randomuser.me/api/portraits/women/44.jpg'),
              ),
              const SizedBox(height: 20),
              const Text(
                "Sarah Johnson",
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Head Nurse",
                style: TextStyle(
                  fontSize: 18,
                  color: AppTheme.lightTextColor,
                ),
              ),
              const SizedBox(height: 20),
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
                child: Row(
                  children: [
                    const Icon(Icons.email, color: AppTheme.primaryColor),
                    const SizedBox(width: 10),
                    const Text("sarah.johnson@healora.com"),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
                child: Row(
                  children: [
                    const Icon(Icons.phone, color: AppTheme.primaryColor),
                    const SizedBox(width: 10),
                    const Text("+1 (555) 123-4567"),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
                child: Row(
                  children: [
                    const Icon(Icons.badge, color: AppTheme.primaryColor),
                    const SizedBox(width: 10),
                    const Text("ID: NH-21093"),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text("CLOSE"),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _logout() {
    // In a real app, you would clear authentication state here
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => LoginScreen(
        toggleThemeMode: widget.toggleThemeMode,
        currentThemeMode: widget.currentThemeMode,
      )),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Check if we're in dark mode based on the actual theme
    final isDarkTheme = Theme.of(context).brightness == Brightness.dark;
    
    // If the local state doesn't match the actual theme, update it
    if (_isDarkMode != isDarkTheme) {
      _isDarkMode = isDarkTheme;
      if (_isDarkMode) {
        _animationController.value = 1.0;
      } else {
        _animationController.value = 0.0;
      }
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        elevation: 0,
      ),
      body: Column(
        children: [
          // Profile Section
          GestureDetector(
            onTap: _showNurseProfile,
            child: Container(
              padding: const EdgeInsets.all(20),
              color: AppTheme.primaryColor,
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 35,
                    backgroundImage: NetworkImage('https://randomuser.me/api/portraits/women/44.jpg'),
                  ),
                  const SizedBox(width: 20),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sarah Johnson',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Head Nurse',
                          style: TextStyle(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_ios, color: Colors.white),
                    onPressed: _showNurseProfile,
                  ),
                ],
              ),
            ),
          ),
          // Settings Options
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: ListTile(
                leading: AnimatedBuilder(
                  animation: _animationController,
                  builder: (context, child) {
                    return Icon(
                      _isDarkMode ? Icons.dark_mode : Icons.light_mode,
                      color: AppTheme.primaryColor,
                    );
                  },
                ),
                title: const Text('Dark Mode'),
                trailing: Switch(
                  value: _isDarkMode,
                  activeColor: AppTheme.primaryColor,
                  onChanged: _toggleDarkMode,
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0),
            child: ElevatedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout, color: Colors.white),
              label: const Text(
                'LOGOUT',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
