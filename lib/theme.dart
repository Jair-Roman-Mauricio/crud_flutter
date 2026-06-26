import 'package:flutter/material.dart';

/// Paleta y tema de la aplicación, inspirado en interfaces oscuras con acento
/// verde lima (estilo "fitness/gaming").
class AppColors {
  static const Color background = Color(0xFF0B0F0B);
  static const Color surface = Color(0xFF161A16);
  static const Color surfaceAlt = Color(0xFF1F261F);
  static const Color accent = Color(0xFFAEE63D); // verde lima
  static const Color accentDark = Color(0xFF8BC22B);
  static const Color textPrimary = Color(0xFFF2F5F0);
  static const Color textSecondary = Color(0xFF9BA39B);
  static const Color danger = Color(0xFFE05D5D);
}

ThemeData buildAppTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.accent,
      secondary: AppColors.accent,
      surface: AppColors.surface,
      onPrimary: Colors.black,
      onSurface: AppColors.textPrimary,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.accent,
      foregroundColor: Colors.black,
    ),
    iconTheme: const IconThemeData(color: AppColors.textPrimary),
  );
}
