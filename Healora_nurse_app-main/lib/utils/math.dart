import 'dart:math' as math;

class Math {
  static double sin(double x) {
    return math.sin(x);
  }

  static double pi = math.pi;
}

class MathUtils {
  static double calculateBMI(double weight, double height) {
    // Convert height from cm to m
    final heightInMeters = height / 100;
    return weight / (heightInMeters * heightInMeters);
  }

  static String getBMICategory(double bmi) {
    if (bmi < 18.5) {
      return 'Underweight';
    } else if (bmi < 25) {
      return 'Normal';
    } else if (bmi < 30) {
      return 'Overweight';
    } else {
      return 'Obese';
    }
  }
}
