import 'package:flutter/material.dart';

/// Material 3 light & dark theme configuration for AkademikFC.
///
/// Uses a deep academic crimson primary paired with warm amber accents
/// so it harmonizes naturally with AkademikQ (Amber) and AkademikFT (Cobalt Blue).
class AppTheme {
  const AppTheme._();

  // Deep academic crimson primary + warm amber secondary accent
  static const Color primaryColor = Color(0xFF991B1B);
  static const Color secondaryColor = Color(0xFFD97706);
  static const Color amberHighlight = Color(0xFFFDE68A);
  static const Color surfaceColor = Color(0xFFFCF8F8);
  static const Color darkSurfaceColor = Color(0xFF130B0C);
  static const Color darkCardColor = Color(0xFF211315);
  static const Color errorColor = Color(0xFFE11D48);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      primary: primaryColor,
      secondary: secondaryColor,
      surface: surfaceColor,
      error: errorColor,
      brightness: Brightness.light,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackground: surfaceColor,
      cardColor: Colors.white,
      borderColor: const Color(0xFFF1E4E4),
      appBarBackground: const Color(0xFF7F1D1D),
      appBarForeground: Colors.white,
    );
  }

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      secondary: const Color(0xFFF59E0B),
      surface: darkSurfaceColor,
      error: const Color(0xFFFB7185),
      brightness: Brightness.dark,
    );

    return _buildTheme(
      colorScheme: colorScheme,
      scaffoldBackground: darkSurfaceColor,
      cardColor: darkCardColor,
      borderColor: Colors.white12,
      appBarBackground: const Color(0xFF450A0A),
      appBarForeground: Colors.white,
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required Color scaffoldBackground,
    required Color cardColor,
    required Color borderColor,
    required Color appBarBackground,
    required Color appBarForeground,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBackground,
        foregroundColor: appBarForeground,
        centerTitle: false,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderColor),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(88, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(88, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
