import 'package:flutter/material.dart';
import 'package:healora/screens/login_screen.dart';
import 'package:healora/utils/theme.dart';
import 'package:healora/widgets/heart_with_ecg.dart';

class SplashScreen extends StatefulWidget {
  final Function toggleThemeMode;
  final ThemeMode currentThemeMode;

  const SplashScreen({
    super.key,
    required this.toggleThemeMode,
    required this.currentThemeMode,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _waveAnimation;
  late Animation<double> _rotateAnimation;

  bool _showText = false;
  bool _showSecondHalf = false;

  // Animation values for medical icons
  final List<double> _iconAnimValues = [0.0, 0.0, 0.0, 0.0];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.2, 0.6, curve: Curves.elasticOut),
      ),
    );

    _waveAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.5, 0.8, curve: Curves.easeInOut),
      ),
    );

    _rotateAnimation = Tween<double>(begin: 0, end: 2 * 3.14159).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.5, 0.9, curve: Curves.easeInOut),
      ),
    );

    _animationController.forward();

    // Show text animation
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) {
        setState(() {
          _showText = true;
        });
      }
    });

    // Show bottom animations
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) {
        setState(() {
          _showSecondHalf = true;
        });
      }
    });

    // Animate medical icons with staggered delays
    Future.delayed(const Duration(milliseconds: 1800), () {
      _animateIconWithDelay(0, 0);
    });

    Future.delayed(const Duration(milliseconds: 2100), () {
      _animateIconWithDelay(1, 0);
    });

    Future.delayed(const Duration(milliseconds: 2400), () {
      _animateIconWithDelay(2, 0);
    });

    Future.delayed(const Duration(milliseconds: 2700), () {
      _animateIconWithDelay(3, 0);
    });

    // Navigate to Login screen - 5 seconds
    Future.delayed(const Duration(milliseconds: 5000), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => LoginScreen(
              toggleThemeMode: widget.toggleThemeMode,
              currentThemeMode: widget.currentThemeMode,
            ),
          ),
        );
      }
    });
  }

  void _animateIconWithDelay(int index, double value) {
    if (!mounted) return;

    if (value < 1.0) {
      setState(() {
        _iconAnimValues[index] = value;
      });

      Future.delayed(const Duration(milliseconds: 16), () {
        _animateIconWithDelay(index, value + 0.05);
      });
    } else {
      setState(() {
        _iconAnimValues[index] = 1.0;
      });
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0A8E5C), // Darker green at the top
              AppTheme.primaryColor, // Primary green in the middle
              Color(0xFFF5F5F5), // Light background at the bottom
            ],
            stops: [0.0, 0.65, 0.65],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(flex: 2),
              // Heart with ECG
              AnimatedBuilder(
                animation: _fadeAnimation,
                builder: (context, child) {
                  return FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: const HeartWithECG(
                        size: 80,
                        heartColor: Color(0xFFE53935),
                        // ecgColor: Colors.white,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 40),
              // Logo and text
              AnimatedOpacity(
                duration: const Duration(milliseconds: 800),
                opacity: _showText ? 1.0 : 0.0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _animationController,
                      builder: (context, child) {
                        return Transform.rotate(
                          angle: _rotateAnimation.value,
                          child: const Icon(
                            Icons.add_box,
                            color: Colors.white,
                            size: 40,
                          ),
                        );
                      },
                    ),
                    const SizedBox(width: 16),
                    const Text(
                      'Healora',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 2.0,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedOpacity(
                duration: const Duration(milliseconds: 800),
                opacity: _showText ? 1.0 : 0.0,
                child: const Text(
                  'Healthcare Management',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              // ECG Line
              AnimatedOpacity(
                duration: const Duration(milliseconds: 800),
                opacity: _showSecondHalf ? 1.0 : 0.0,
                child: SizedBox(
                  height: 80,
                  width: 300,
                  child: CustomPaint(
                    painter: ECGPainter(
                      animation: _animationController,
                      color: Colors.white,
                    ),
                    size: const Size(300, 80),
                  ),
                ),
              ),
              const Spacer(),
              // Medical icons at the bottom
              if (_showSecondHalf)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildMedicalIcon(
                          Icons.medication_rounded, 'Medication', 0),
                      _buildMedicalIcon(Icons.healing_rounded, 'Healing', 1),
                      _buildMedicalIcon(
                          Icons.medical_services_rounded, 'Services', 2),
                      _buildMedicalIcon(
                          Icons.monitor_heart_rounded, 'Monitoring', 3),
                    ],
                  ),
                ),
              const SizedBox(height: 30),
              if (_showSecondHalf)
                Column(
                  children: [
                    CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppTheme.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Loading...',
                      style: TextStyle(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMedicalIcon(IconData icon, String label, int index) {
    final value = _iconAnimValues[index];

    return Transform.scale(
      scale: value,
      child: Opacity(
        opacity: value,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 5,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                color: Colors.grey[800],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ECGPainter extends CustomPainter {
  final Animation<double> animation;
  final Color color;

  ECGPainter({
    required this.animation,
    required this.color,
  }) : super(repaint: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final width = size.width;
    final height = size.height;

    const double lineSegments = 40;
    final segmentWidth = width / lineSegments;

    // Start point at the left middle
    path.moveTo(0, height / 2);

    // Draw the flat line until the heartbeat spike
    double currentX = 0;

    for (int i = 0; i < lineSegments; i++) {
      double progress = i / lineSegments;

      // Calculate how far through the animation we are
      double animValue = (animation.value * 1.5) % 1.0;

      // Draw spikes for the heartbeat section
      if (progress > animValue - 0.25 && progress < animValue) {
        // First small bump up
        path.lineTo(currentX + segmentWidth * 0.1, height * 0.4);

        // Back down and negative dip
        path.lineTo(currentX + segmentWidth * 0.2, height * 0.6);

        // Big spike up
        path.lineTo(currentX + segmentWidth * 0.3, height * 0.1);

        // Down to below baseline
        path.lineTo(currentX + segmentWidth * 0.4, height * 0.8);

        // Return to baseline
        path.lineTo(currentX + segmentWidth * 0.5, height / 2);

        // Move past this section
        currentX += segmentWidth;
      } else {
        // Normal baseline
        path.lineTo(currentX + segmentWidth, height / 2);
        currentX += segmentWidth;
      }
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
