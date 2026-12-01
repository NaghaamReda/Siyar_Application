import 'package:flutter/material.dart';

/// Centralized color palette and visual tokens for Siyar Al-Sahaba.
///
/// Visual hierarchy:
/// - Primary: Warm Parchment & Classical Manuscript neutrals
/// - Secondary: Antique Gold (#B08A3E) & Terracotta Rust (#96442E)
/// - Typography & Accents: Deep Umber (#2E2012) & Muted Brown (#5C4830)
class AppColors {
  AppColors._();

  // ==========================================
  // LIGHT THEME (Classical Manuscript Neutrals)
  // ==========================================
  static const Color parchment = Color(0xFFF2E7CF);
  static const Color parchmentLight = Color(0xFFFBF8F0);
  static const Color parchmentSurface = Color(0xFFF8EFDC);
  static const Color parchmentCard = Color(0xFFFAF4E8);
  static const Color borderWarm = Color(0xFFE0D3BC);
  static const Color borderLight = Color(0xFFDECDB4);

  // Classical Light Primary Accents
  static const Color gold = Color(0xFFB08A3E);
  static const Color goldLight = Color(0xFFD4B36A);
  static const Color goldDark = Color(0xFF8F6C2A);
  static const Color rust = Color(0xFF96442E);
  static const Color deepUmber = Color(0xFF2E2012);
  static const Color mutedBrown = Color(0xFF5C4830);
  static const Color subtleBrown = Color(0xFF7A644D);

  // ==========================================
  // DARK THEME (Nocturnal Manuscript Palette)
  // ==========================================
  /// Deep Midnight Navy (#0B132B) - Base nocturnal canvas
  static const Color darkMidnightNavy = Color(0xFF0B132B);

  /// Nocturnal Slate (#152238) - Primary content cards and surfaces
  static const Color darkSlateNavy = Color(0xFF152238);

  /// Elevated Navy (#1D2D4A) - Modals, dialogs, elevated chips
  static const Color darkElevatedNavy = Color(0xFF1D2D4A);

  /// Recessed Navy (#101A2E) - Input wells and recessed backgrounds
  static const Color darkRecessedNavy = Color(0xFF101A2E);

  /// Celestial Border (#283A5A) - Structural divider lines
  static const Color darkBorder = Color(0xFF283A5A);
  static const Color darkBorderLight = Color(0xFF384F78);

  /// Warm Ivory (#F4ECE1) - High-legibility nocturnal primary text
  static const Color darkIvory = Color(0xFFF4ECE1);

  /// Warm Sand (#D8CABE) - Secondary text, subtitles, citations (high contrast)
  static const Color darkSand = Color(0xFFD8CABE);

  /// Dusk Slate (#9EAFC2) - Muted labels, timestamps, inactive icons (enhanced contrast)
  static const Color darkMuted = Color(0xFF9EAFC2);

  /// Burnished Gold (#D4AF37) - Primary nocturnal brand accent
  static const Color darkGold = Color(0xFFD4AF37);
  static const Color darkGoldLight = Color(0xFFE5C568);
  static const Color darkGoldDark = Color(0xFFB59325);

  /// Desert Terracotta (#D97757) - Companion warm accent
  static const Color darkTerracotta = Color(0xFFD97757);

  /// Success & Verified States
  static const Color success = Color(0xFF2E6B47);
  static const Color darkSuccess = Color(0xFF38A169);
  static const Color darkError = Color(0xFFE53E3E);

  // ==========================================
  // CONTEXT-AWARE SEMANTIC RESOLVERS
  // ==========================================
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color canvas(BuildContext context) =>
      isDark(context) ? darkMidnightNavy : parchment;

  static Color surface(BuildContext context) =>
      isDark(context) ? darkSlateNavy : parchmentCard;

  static Color surfaceElevated(BuildContext context) =>
      isDark(context) ? darkElevatedNavy : parchmentLight;

  static Color surfaceSecondary(BuildContext context) =>
      isDark(context) ? darkElevatedNavy : parchmentSurface;

  static Color surfaceRecessed(BuildContext context) =>
      isDark(context) ? darkRecessedNavy : parchmentSurface;

  static Color border(BuildContext context) =>
      isDark(context) ? darkBorder : borderWarm;

  static Color borderSubtle(BuildContext context) =>
      isDark(context) ? darkBorderLight : borderLight;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? darkIvory : deepUmber;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? darkSand : mutedBrown;

  static Color textMuted(BuildContext context) =>
      isDark(context) ? darkMuted : subtleBrown;

  static Color primaryAccent(BuildContext context) =>
      isDark(context) ? darkGold : rust;

  static Color secondaryAccent(BuildContext context) =>
      isDark(context) ? darkTerracotta : gold;

  static Color goldAccent(BuildContext context) =>
      isDark(context) ? darkGold : gold;

  static Color warmAccent(BuildContext context) =>
      isDark(context) ? darkTerracotta : rust;
}

/// Ergonomic syntax sugar on [BuildContext] for theme-adaptive styling.
extension AppThemeContext on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
  bool get isDark => isDarkMode;
  Color get canvasColor => AppColors.canvas(this);
  Color get surfaceColor => AppColors.surface(this);
  Color get surfaceElevated => AppColors.surfaceElevated(this);
  Color get surfaceSecondary => AppColors.surfaceSecondary(this);
  Color get surfaceRecessed => AppColors.surfaceRecessed(this);
  Color get borderColor => AppColors.border(this);
  Color get borderSubtle => AppColors.borderSubtle(this);
  Color get textPrimary => AppColors.textPrimary(this);
  Color get textSecondary => AppColors.textSecondary(this);
  Color get textMuted => AppColors.textMuted(this);
  Color get primaryAccent => AppColors.primaryAccent(this);
  Color get secondaryAccent => AppColors.secondaryAccent(this);
  Color get goldColor => AppColors.goldAccent(this);
  Color get warmAccent => AppColors.warmAccent(this);
}
