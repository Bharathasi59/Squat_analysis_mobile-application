import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
 
class AppColors {
  // Backgrounds
  static const bg         = Color(0xFF080C10);
  static const surface    = Color(0xFF0F1419);
  static const card       = Color(0xFF141B22);
  static const cardBorder = Color(0xFF1E2A35);
 
  // Accents
  static const cyan       = Color(0xFF00E5FF);
  static const green      = Color(0xFF00E676);
  static const orange     = Color(0xFFFF6D00);
  static const amber      = Color(0xFFFFB300);
  static const purple     = Color(0xFF7C4DFF);
  static const red        = Color(0xFFFF1744);
 
  // Text
  static const textPrimary   = Color(0xFFECF0F1);
  static const textSecondary = Color(0xFF7F8C9A);
  static const textMuted     = Color(0xFF3D5060);
}
 
class AppTheme {
  static ThemeData get theme => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary:   AppColors.cyan,
      secondary: AppColors.green,
      surface:   AppColors.surface,
      error:     AppColors.red,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: AppColors.textPrimary),
      titleTextStyle: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.3,
      ),
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    ),
  );
}