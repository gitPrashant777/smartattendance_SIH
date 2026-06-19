import 'package:flutter/material.dart';

class AppColors {
  static const Color background = Color(0xFF0D1421);
  static const Color backgroundAlt = Color(0xFF1A2332);
  static const Color surface = Color(0xFF1E293B);
  static const Color surfaceAlt = Color(0xFF0F172A);
  static const Color primary = Color(0xFF3B82F6);
  static const Color accent = Color(0xFF00F5FF);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Colors.white70;
  static const Color textMuted = Colors.white60;

  static const LinearGradient appGradient = LinearGradient(
    colors: [background, backgroundAlt],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [accent, primary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
