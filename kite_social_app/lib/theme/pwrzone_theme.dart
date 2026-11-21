import 'package:flutter/material.dart';

/// Color tokens for the Midnight Ocean dark palette.
class PwrZoneColors {
  PwrZoneColors._();

  static const Color scaffoldBg = Color(0xFF020617); // slate-950
  static const Color surface = Color(0xFF0F172A); // slate-900
  static const Color surfaceElevated = Color(0xFF162033);
  static const Color inputFill = Color(0xFF0B1120);
  static const Color border = Color(0xFF1E293B); // slate-800

  static const Color primaryCyan = Color(0xFF06B6D4); // Electric Cyan
  static const Color oceanBlue = Color(0xFF0284C7); // Ocean Blue
  static const Color clubGold = Color(0xFFF59E0B); // Record / Club Gold
  static const Color verifiedEmerald = Color(0xFF10B981); // Verified Emerald
  static const Color errorRose = Color(0xFFF43F5E); // Error Rose

  static const Color textPrimary = Color(0xFFF8FAFC); // slate-50
  static const Color textSecondary = Color(0xFFCBD5E1); // slate-300
  static const Color textMuted = Color(0xFF94A3B8); // slate-400
  static const Color textSubtle = Color(0xFF64748B); // slate-500
}

/// Material 3 dark theme configuration for PWRZONE.
class PwrZoneTheme {
  PwrZoneTheme._();

  static ThemeData get darkTheme {
    const colorScheme = ColorScheme.dark(
      brightness: Brightness.dark,
      primary: PwrZoneColors.primaryCyan,
      onPrimary: PwrZoneColors.scaffoldBg,
      secondary: PwrZoneColors.oceanBlue,
      onSecondary: PwrZoneColors.textPrimary,
      tertiary: PwrZoneColors.clubGold,
      onTertiary: PwrZoneColors.scaffoldBg,
      surface: PwrZoneColors.surface,
      onSurface: PwrZoneColors.textPrimary,
      error: PwrZoneColors.errorRose,
      onError: PwrZoneColors.textPrimary,
      outline: PwrZoneColors.border,
      outlineVariant: PwrZoneColors.border,
      surfaceContainerHighest: PwrZoneColors.surfaceElevated,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: PwrZoneColors.scaffoldBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: PwrZoneColors.surface,
        foregroundColor: PwrZoneColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: PwrZoneColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: PwrZoneColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: PwrZoneColors.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: PwrZoneColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: PwrZoneColors.border),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: PwrZoneColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: PwrZoneColors.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: PwrZoneColors.inputFill,
        hintStyle: const TextStyle(color: PwrZoneColors.textSubtle, fontSize: 14),
        labelStyle: const TextStyle(color: PwrZoneColors.textMuted, fontSize: 14),
        prefixIconColor: PwrZoneColors.textMuted,
        suffixIconColor: PwrZoneColors.textMuted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PwrZoneColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PwrZoneColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PwrZoneColors.primaryCyan, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PwrZoneColors.errorRose),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: PwrZoneColors.errorRose, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: PwrZoneColors.primaryCyan,
          foregroundColor: PwrZoneColors.scaffoldBg,
          disabledBackgroundColor: PwrZoneColors.border,
          disabledForegroundColor: PwrZoneColors.textSubtle,
          elevation: 0,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: PwrZoneColors.textPrimary,
          side: const BorderSide(color: PwrZoneColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: PwrZoneColors.primaryCyan,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: PwrZoneColors.surfaceElevated,
        selectedColor: PwrZoneColors.primaryCyan.withValues(alpha: 0.18),
        disabledColor: PwrZoneColors.surface,
        labelStyle: const TextStyle(
          color: PwrZoneColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          color: PwrZoneColors.primaryCyan,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        side: const BorderSide(color: PwrZoneColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: PwrZoneColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: PwrZoneColors.primaryCyan.withValues(alpha: 0.16),
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? PwrZoneColors.primaryCyan : PwrZoneColors.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: isSelected ? PwrZoneColors.primaryCyan : PwrZoneColors.textMuted,
          );
        }),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: PwrZoneColors.primaryCyan,
        unselectedLabelColor: PwrZoneColors.textMuted,
        indicatorColor: PwrZoneColors.primaryCyan,
        dividerColor: PwrZoneColors.border,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: PwrZoneColors.surfaceElevated,
        contentTextStyle: const TextStyle(color: PwrZoneColors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: PwrZoneColors.border),
        ),
      ),
    );
  }
}
