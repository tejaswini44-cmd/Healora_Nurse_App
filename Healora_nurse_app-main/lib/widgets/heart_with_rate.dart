import 'package:flutter/material.dart';

class HeartWithRate extends StatelessWidget {
  final double size;
  final Color heartColor;
  // final Color rateColor; // No longer used
  // final int pulseRate; // No longer used

  const HeartWithRate({
    super.key,
    required this.size,
    this.heartColor = const Color(0xFFE53935),
    // this.rateColor = Colors.white, // No longer used
    // this.pulseRate = 75, // No longer used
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
