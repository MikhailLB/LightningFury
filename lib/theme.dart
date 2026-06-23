import 'package:flutter/material.dart';

class AppColors {
  static const Color deepNavy = Color(0xFF0A1A3A);
  static const Color navy = Color(0xFF112A52);
  static const Color gold = Color(0xFFE8B84B);
  static const Color lightGold = Color(0xFFF7DD8E);
  static const Color electric = Color(0xFF6FB7FF);
  static const Color white = Color(0xFFF5F7FF);
  static const Color purple = Color(0xFF7B5CD6);
}

class AppGradients {
  static const LinearGradient sky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [AppColors.navy, AppColors.deepNavy],
  );

  static const LinearGradient goldButton = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.lightGold, AppColors.gold],
  );
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.deepNavy,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.gold,
      brightness: Brightness.dark,
      primary: AppColors.gold,
      surface: AppColors.navy,
    ),
    fontFamily: 'Serif',
  );
}
