import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Central theme definitions for Siyar Al-Sahaba.
/// Provides refined [lightAppTheme] (Classical Vellum) and [darkAppTheme] (Nocturnal Manuscript).
class AppTheme {
  AppTheme._();

  // ==========================================
  // LIGHT THEME (Classical Manuscript Vellum)
  // ==========================================
  static final ThemeData light = ThemeData(
    useMaterial3: true,
    fontFamily: 'Amiri',
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.parchment,
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.gold,
      onPrimary: AppColors.parchmentLight,
      secondary: AppColors.rust,
      onSecondary: AppColors.parchmentLight,
      surface: AppColors.parchment,
      onSurface: AppColors.deepUmber,
      onSurfaceVariant: AppColors.mutedBrown,
      error: AppColors.rust,
      onError: Colors.white,
      outline: AppColors.borderWarm,
      outlineVariant: AppColors.borderLight,
    ),
    iconTheme: const IconThemeData(color: AppColors.deepUmber),
    primaryIconTheme: const IconThemeData(color: AppColors.gold),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.deepUmber,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.parchment,
      foregroundColor: AppColors.deepUmber,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: AppColors.deepUmber),
      titleTextStyle: TextStyle(
        fontFamily: 'Aref Ruqaa',
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColors.deepUmber,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.parchmentCard,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.borderWarm, width: 1.0),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.borderWarm,
      thickness: 1.0,
      space: 1.0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.parchment,
      indicatorColor: AppColors.gold.withValues(alpha: 0.18),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: AppColors.rust);
        }
        return const IconThemeData(color: AppColors.mutedBrown);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: AppColors.rust,
          );
        }
        return const TextStyle(
          fontFamily: 'Amiri',
          fontSize: 12,
          color: AppColors.mutedBrown,
        );
      }),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.parchment,
      selectedItemColor: AppColors.rust,
      unselectedItemColor: AppColors.mutedBrown,
      selectedIconTheme: IconThemeData(color: AppColors.rust),
      unselectedIconTheme: IconThemeData(color: AppColors.mutedBrown),
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontFamily: 'Aref Ruqaa', fontWeight: FontWeight.bold, color: AppColors.deepUmber),
      displayMedium: TextStyle(fontFamily: 'Aref Ruqaa', fontWeight: FontWeight.bold, color: AppColors.deepUmber),
      displaySmall: TextStyle(fontFamily: 'Aref Ruqaa', fontWeight: FontWeight.bold, color: AppColors.deepUmber),
      headlineLarge: TextStyle(fontFamily: 'Aref Ruqaa', fontWeight: FontWeight.bold, color: AppColors.deepUmber),
      headlineMedium: TextStyle(fontFamily: 'Aref Ruqaa', fontWeight: FontWeight.bold, color: AppColors.deepUmber),
      headlineSmall: TextStyle(fontFamily: 'Aref Ruqaa', fontWeight: FontWeight.bold, color: AppColors.deepUmber),
      titleLarge: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold, color: AppColors.deepUmber),
      titleMedium: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold, color: AppColors.deepUmber),
      titleSmall: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.w600, color: AppColors.mutedBrown),
      bodyLarge: TextStyle(fontFamily: 'Amiri', color: AppColors.deepUmber, height: 1.7),
      bodyMedium: TextStyle(fontFamily: 'Amiri', color: AppColors.deepUmber, height: 1.6),
      bodySmall: TextStyle(fontFamily: 'Amiri', color: AppColors.mutedBrown),
      labelLarge: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold, color: AppColors.deepUmber),
      labelMedium: TextStyle(fontFamily: 'Amiri', color: AppColors.mutedBrown),
      labelSmall: TextStyle(fontFamily: 'Amiri', color: AppColors.subtleBrown),
    ),
  );

  // ==========================================
  // DARK THEME (Nocturnal Manuscript Navy)
  // ==========================================
  static final ThemeData dark = ThemeData(
    useMaterial3: true,
    fontFamily: 'Amiri',
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.darkMidnightNavy,
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: AppColors.darkGold,
      onPrimary: AppColors.darkMidnightNavy,
      secondary: AppColors.darkTerracotta,
      onSecondary: AppColors.darkMidnightNavy,
      surface: AppColors.darkSlateNavy,
      onSurface: AppColors.darkIvory,
      onSurfaceVariant: AppColors.darkSand,
      error: AppColors.darkError,
      onError: Colors.white,
      outline: AppColors.darkBorder,
      outlineVariant: AppColors.darkBorderLight,
    ),
    iconTheme: const IconThemeData(color: AppColors.darkIvory),
    primaryIconTheme: const IconThemeData(color: AppColors.darkGold),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.darkIvory,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.darkMidnightNavy,
      foregroundColor: AppColors.darkIvory,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: IconThemeData(color: AppColors.darkIvory),
      titleTextStyle: TextStyle(
        fontFamily: 'Aref Ruqaa',
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: AppColors.darkIvory,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.darkSlateNavy,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.darkBorder, width: 1.0),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.darkBorder,
      thickness: 1.0,
      space: 1.0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.darkSlateNavy,
      indicatorColor: AppColors.darkGold.withValues(alpha: 0.2),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: AppColors.darkGold);
        }
        return const IconThemeData(color: AppColors.darkSand);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(
            fontFamily: 'Amiri',
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: AppColors.darkGold,
          );
        }
        return const TextStyle(
          fontFamily: 'Amiri',
          fontSize: 12,
          color: AppColors.darkSand,
        );
      }),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.darkSlateNavy,
      selectedItemColor: AppColors.darkGold,
      unselectedItemColor: AppColors.darkSand,
      selectedIconTheme: IconThemeData(color: AppColors.darkGold),
      unselectedIconTheme: IconThemeData(color: AppColors.darkSand),
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(fontFamily: 'Aref Ruqaa', fontWeight: FontWeight.bold, color: AppColors.darkIvory),
      displayMedium: TextStyle(fontFamily: 'Aref Ruqaa', fontWeight: FontWeight.bold, color: AppColors.darkIvory),
      displaySmall: TextStyle(fontFamily: 'Aref Ruqaa', fontWeight: FontWeight.bold, color: AppColors.darkIvory),
      headlineLarge: TextStyle(fontFamily: 'Aref Ruqaa', fontWeight: FontWeight.bold, color: AppColors.darkIvory),
      headlineMedium: TextStyle(fontFamily: 'Aref Ruqaa', fontWeight: FontWeight.bold, color: AppColors.darkIvory),
      headlineSmall: TextStyle(fontFamily: 'Aref Ruqaa', fontWeight: FontWeight.bold, color: AppColors.darkIvory),
      titleLarge: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold, color: AppColors.darkIvory),
      titleMedium: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold, color: AppColors.darkIvory),
      titleSmall: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.w600, color: AppColors.darkSand),
      bodyLarge: TextStyle(fontFamily: 'Amiri', color: AppColors.darkIvory, height: 1.7),
      bodyMedium: TextStyle(fontFamily: 'Amiri', color: AppColors.darkIvory, height: 1.6),
      bodySmall: TextStyle(fontFamily: 'Amiri', color: AppColors.darkSand),
      labelLarge: TextStyle(fontFamily: 'Amiri', fontWeight: FontWeight.bold, color: AppColors.darkIvory),
      labelMedium: TextStyle(fontFamily: 'Amiri', color: AppColors.darkSand),
      labelSmall: TextStyle(fontFamily: 'Amiri', color: AppColors.darkMuted),
    ),
  );
}
