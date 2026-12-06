import 'package:flutter/material.dart';

/// Backward-compatible color constants aligned with Apple HIG OLED Dark tokens.
class PwrZoneColors {
  PwrZoneColors._();

  static const Color scaffoldBg = Color(0xFF000000);
  static const Color surface = Color(0xFF161618);
  static const Color surfaceElevated = Color(0xFF262629);
  static const Color inputFill = Color(0xFF1C1C1E);
  static const Color border = Color(0x1AFFFFFF);

  static const Color primaryCyan = Color(0xFF0A84FF);
  static const Color oceanBlue = Color(0xFF007AFF);
  static const Color clubGold = Color(0xFFFF9F0A);
  static const Color verifiedEmerald = Color(0xFF30D158);
  static const Color errorRose = Color(0xFFFF453A);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8E8E93);
  static const Color textMuted = Color(0xFF8E8E93);
  static const Color textSubtle = Color(0xFF636366);
}

/// Wind speed color thresholds in knots, matching Windfinder / PwrZone v3 scale.
const List<int> windSpeedSteps = [12, 17, 22, 27, 32];

const List<Color> _windDarkPalette = [
  Color(0xFF8E8E93),
  Color(0xFF32D74B),
  Color(0xFFFFD60A),
  Color(0xFFFF9F0A),
  Color(0xFFFF453A),
  Color(0xFFBF5AF2),
];

const List<Color> _windLightPalette = [
  Color(0xFF8E8E93),
  Color(0xFF1F9D44),
  Color(0xFFA67C00),
  Color(0xFFC96300),
  Color(0xFFD70015),
  Color(0xFF8944AB),
];

int windLevel(double kts) {
  var level = 0;
  while (level < windSpeedSteps.length && kts >= windSpeedSteps[level]) {
    level++;
  }
  return level;
}

Color windColor(double kts, Brightness brightness) {
  final idx = windLevel(kts);
  return brightness == Brightness.light
      ? _windLightPalette[idx]
      : _windDarkPalette[idx];
}

Color windSoftBg(double kts, Brightness brightness) {
  final base = _windDarkPalette[windLevel(kts)];
  return base.withValues(alpha: brightness == Brightness.light ? 0.20 : 0.17);
}

List<Color> windLegendColors(Brightness brightness) =>
    brightness == Brightness.light ? _windLightPalette : _windDarkPalette;

/// Semantic Apple HIG design tokens for OLED Dark and Beach Light modes.
@immutable
class PwrZonePalette extends ThemeExtension<PwrZonePalette> {
  final Brightness brightness;
  final Color bg;
  final Color card;
  final Color elevated;
  final Color glassBg;
  final Color glassNav;
  final Color hairline;
  final Color threadLine;
  final Color text;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color gold;
  final Color goldSoft;
  final Color green;
  final Color red;
  final Color segBg;
  final Color segPill;
  final Color bubbleIn;

  const PwrZonePalette({
    required this.brightness,
    required this.bg,
    required this.card,
    required this.elevated,
    required this.glassBg,
    required this.glassNav,
    required this.hairline,
    required this.threadLine,
    required this.text,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.gold,
    required this.goldSoft,
    required this.green,
    required this.red,
    required this.segBg,
    required this.segPill,
    required this.bubbleIn,
  });

  bool get isDark => brightness == Brightness.dark;

  static const PwrZonePalette dark = PwrZonePalette(
    brightness: Brightness.dark,
    bg: Color(0xFF000000),
    card: Color(0xFF161618),
    elevated: Color(0xFF262629),
    glassBg: Color(0xC70E0E10),
    glassNav: Color(0xD1101012),
    hairline: Color(0x1AFFFFFF),
    threadLine: Color(0x2EFFFFFF),
    text: Color(0xFFFFFFFF),
    textSecondary: Color(0xFF8E8E93),
    textMuted: Color(0xFF636366),
    accent: Color(0xFF0A84FF),
    accentSoft: Color(0x290A84FF),
    gold: Color(0xFFFF9F0A),
    goldSoft: Color(0x29FF9F0A),
    green: Color(0xFF30D158),
    red: Color(0xFFFF453A),
    segBg: Color(0x3D767680),
    segPill: Color(0xFF636366),
    bubbleIn: Color(0xFF262629),
  );

  static const PwrZonePalette light = PwrZonePalette(
    brightness: Brightness.light,
    bg: Color(0xFFFFFFFF),
    card: Color(0xFFF2F2F7),
    elevated: Color(0xFFE5E5EA),
    glassBg: Color(0xD1FFFFFF),
    glassNav: Color(0xDBF9F9FB),
    hairline: Color(0x243C3C43),
    threadLine: Color(0x383C3C43),
    text: Color(0xFF000000),
    textSecondary: Color(0xFF6C6C70),
    textMuted: Color(0xFF8E8E93),
    accent: Color(0xFF007AFF),
    accentSoft: Color(0x1F007AFF),
    gold: Color(0xFFD97706),
    goldSoft: Color(0x1FD97706),
    green: Color(0xFF28CD41),
    red: Color(0xFFFF3B30),
    segBg: Color(0x1F767680),
    segPill: Color(0xFFFFFFFF),
    bubbleIn: Color(0xFFE9E9EB),
  );

  @override
  PwrZonePalette copyWith({
    Brightness? brightness,
    Color? bg,
    Color? card,
    Color? elevated,
    Color? glassBg,
    Color? glassNav,
    Color? hairline,
    Color? threadLine,
    Color? text,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? accentSoft,
    Color? gold,
    Color? goldSoft,
    Color? green,
    Color? red,
    Color? segBg,
    Color? segPill,
    Color? bubbleIn,
  }) {
    return PwrZonePalette(
      brightness: brightness ?? this.brightness,
      bg: bg ?? this.bg,
      card: card ?? this.card,
      elevated: elevated ?? this.elevated,
      glassBg: glassBg ?? this.glassBg,
      glassNav: glassNav ?? this.glassNav,
      hairline: hairline ?? this.hairline,
      threadLine: threadLine ?? this.threadLine,
      text: text ?? this.text,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      gold: gold ?? this.gold,
      goldSoft: goldSoft ?? this.goldSoft,
      green: green ?? this.green,
      red: red ?? this.red,
      segBg: segBg ?? this.segBg,
      segPill: segPill ?? this.segPill,
      bubbleIn: bubbleIn ?? this.bubbleIn,
    );
  }

  @override
  PwrZonePalette lerp(ThemeExtension<PwrZonePalette>? other, double t) {
    if (other is! PwrZonePalette) return this;
    return t < 0.5 ? this : other;
  }
}

extension PwrZoneThemeContext on BuildContext {
  PwrZonePalette get pz {
    final ext = Theme.of(this).extension<PwrZonePalette>();
    if (ext != null) return ext;
    return Theme.of(this).brightness == Brightness.light
        ? PwrZonePalette.light
        : PwrZonePalette.dark;
  }
}

/// Material 3 theme configurations for PWRZONE (OLED Dark and Beach Light).
class PwrZoneTheme {
  PwrZoneTheme._();

  static ThemeData get darkTheme => _buildTheme(PwrZonePalette.dark);
  static ThemeData get lightTheme => _buildTheme(PwrZonePalette.light);

  static ThemeData _buildTheme(PwrZonePalette p) {
    final colorScheme = ColorScheme(
      brightness: p.brightness,
      primary: p.accent,
      onPrimary: Colors.white,
      secondary: p.accent,
      onSecondary: Colors.white,
      tertiary: p.gold,
      onTertiary: p.isDark ? Colors.black : Colors.white,
      surface: p.card,
      onSurface: p.text,
      error: p.red,
      onError: Colors.white,
      outline: p.hairline,
      outlineVariant: p.hairline,
      surfaceContainerHighest: p.elevated,
    );

    const tabular = [FontFeature.tabularFigures()];

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.bg,
      extensions: [p],
      textTheme: ThemeData(brightness: p.brightness).textTheme.apply(
            bodyColor: p.text,
            displayColor: p.text,
          ).copyWith(
            bodyLarge: TextStyle(color: p.text, fontFeatures: tabular),
            bodyMedium: TextStyle(color: p.text, fontFeatures: tabular),
            bodySmall: TextStyle(color: p.textSecondary, fontFeatures: tabular),
            titleLarge: TextStyle(
              color: p.text,
              fontWeight: FontWeight.w700,
              fontFeatures: tabular,
            ),
            titleMedium: TextStyle(
              color: p.text,
              fontWeight: FontWeight.w600,
              fontFeatures: tabular,
            ),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.bg,
        foregroundColor: p.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          fontFeatures: tabular,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.hairline, width: 0.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.hairline, width: 0.5),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: p.hairline,
        thickness: 0.5,
        space: 0.5,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.isDark ? p.elevated : p.card,
        hintStyle: TextStyle(color: p.textMuted, fontSize: 14),
        labelStyle: TextStyle(color: p.textSecondary, fontSize: 14),
        prefixIconColor: p.textSecondary,
        suffixIconColor: p.textSecondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.hairline, width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.hairline, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.red, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: p.elevated,
          disabledForegroundColor: p.textMuted,
          elevation: 0,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          side: BorderSide(color: p.hairline),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.card,
        selectedColor: p.accentSoft,
        disabledColor: p.elevated,
        labelStyle: TextStyle(
          color: p.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          color: p.accent,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
        side: BorderSide(color: p.hairline, width: 0.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.elevated,
        contentTextStyle: TextStyle(color: p.text, fontWeight: FontWeight.w600),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
          side: BorderSide(color: p.hairline, width: 0.5),
        ),
      ),
    );
  }
}
