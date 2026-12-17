import 'package:flutter/material.dart';
// healora/utils/theme.dart is no longer needed for this simplified widget

class HeartWithECG extends StatelessWidget {
  final double size;
  final Color heartColor;
  // final Color ecgColor; // No longer used

  const HeartWithECG({
    super.key,
    required this.size,
    this.heartColor = const Color(0xFFE53935),
    // this.ecgColor = Colors.white, // No longer used
  });

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.favorite,
      color: heartColor,
      size: size,
    );
  }
}

// HeartClipper class is no longer needed
// ECGLinePainter class is no longer needed
