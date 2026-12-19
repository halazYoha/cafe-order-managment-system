import 'package:flutter/material.dart';

/// All colours used in the app live here.
/// Every widget references these constants — no colour is hardcoded elsewhere.
class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF6F4E37); // coffee brown
  static const Color primaryLight = Color(0xFF9C7B5E);
  static const Color primaryDark = Color(0xFF4A3425);

  // Accent
  static const Color accent = Color(0xFFC8963E); // golden amber

  // Backgrounds
  static const Color background = Color(0xFFFFF8F0); // warm cream
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF5EDE3);

  // Text
  static const Color textPrimary = Color(0xFF2C2C2C);
  static const Color textSecondary = Color(0xFF757575);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textHint = Color(0xFFBDBDBD);

  // Status colours
  static const Color statusPending = Color(0xFF9E9E9E);
  static const Color statusPreparing = Color(0xFFFF9800);
  static const Color statusCompleted = Color(0xFF4CAF50);

  // Semantic
  static const Color error = Color(0xFFE53935);
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFF9800);
  static const Color info = Color(0xFF2196F3);

  // Divider / border
  static const Color divider = Color(0xFFE0D5C8);
  static const Color border = Color(0xFFD6C5B0);
}
