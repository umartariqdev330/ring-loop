import 'package:flutter/material.dart';

/// Clean Minimal Studio design tokens: airy off-white & slate surfaces,
/// refined indigo primary with crisp teal & emerald status accents.
abstract final class StudioColors {
  static const Color indigo = Color(0xFF4F46E5);
  static const Color indigoLight = Color(0xFF818CF8);
  static const Color teal = Color(0xFF0D9488);
  static const Color emerald = Color(0xFF10B981);
  static const Color amber = Color(0xFFF59E0B);
  static const Color rose = Color(0xFFE11D48);

  // Light surfaces
  static const Color lightCanvas = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFF1F5F9);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightTextMuted = Color(0xFF64748B);

  // Dark surfaces
  static const Color darkCanvas = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkSurfaceAlt = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF283548);
  static const Color darkText = Color(0xFFF8FAFC);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [indigo, teal],
  );
}

/// Theme extension for crisp hairline borders and semantic status colors.
class StudioPalette extends ThemeExtension<StudioPalette> {
  const StudioPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.accent,
    required this.success,
    required this.warning,
    required this.danger,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color accent;
  final Color success;
  final Color warning;
  final Color danger;

  static const StudioPalette light = StudioPalette(
    canvas: StudioColors.lightCanvas,
    surface: StudioColors.lightSurface,
    surfaceAlt: StudioColors.lightSurfaceAlt,
    border: StudioColors.lightBorder,
    textPrimary: StudioColors.lightText,
    textMuted: StudioColors.lightTextMuted,
    accent: StudioColors.teal,
    success: StudioColors.emerald,
    warning: StudioColors.amber,
    danger: StudioColors.rose,
  );

  static const StudioPalette dark = StudioPalette(
    canvas: StudioColors.darkCanvas,
    surface: StudioColors.darkSurface,
    surfaceAlt: StudioColors.darkSurfaceAlt,
    border: StudioColors.darkBorder,
    textPrimary: StudioColors.darkText,
    textMuted: StudioColors.darkTextMuted,
    accent: StudioColors.teal,
    success: StudioColors.emerald,
    warning: StudioColors.amber,
    danger: StudioColors.rose,
  );

  @override
  StudioPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    Color? textPrimary,
    Color? textMuted,
    Color? accent,
    Color? success,
    Color? warning,
    Color? danger,
  }) {
    return StudioPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
    );
  }

  @override
  StudioPalette lerp(ThemeExtension<StudioPalette>? other, double t) {
    if (other is! StudioPalette) return this;
    return StudioPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}

extension StudioThemeContext on BuildContext {
  StudioPalette get studio =>
      Theme.of(this).extension<StudioPalette>() ?? StudioPalette.light;
}

ThemeData buildAppTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final palette = isDark ? StudioPalette.dark : StudioPalette.light;

  final baseScheme = ColorScheme.fromSeed(
    seedColor: StudioColors.indigo,
    brightness: brightness,
  );

  final colors = baseScheme.copyWith(
    primary: isDark ? StudioColors.indigoLight : StudioColors.indigo,
    onPrimary: isDark ? StudioColors.darkCanvas : Colors.white,
    secondary: StudioColors.teal,
    surface: palette.surface,
    surfaceContainerLowest: palette.canvas,
    surfaceContainerLow: palette.surface,
    surfaceContainer: palette.surfaceAlt,
    surfaceContainerHigh: palette.surfaceAlt,
    surfaceContainerHighest: palette.surfaceAlt,
    onSurface: palette.textPrimary,
    onSurfaceVariant: palette.textMuted,
    outline: palette.border,
    outlineVariant: palette.border,
    error: StudioColors.rose,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: colors,
    scaffoldBackgroundColor: palette.canvas,
    extensions: [palette],
    appBarTheme: AppBarTheme(
      backgroundColor: palette.canvas,
      foregroundColor: palette.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: palette.textPrimary,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: palette.surface,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: palette.border, width: 1),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: palette.border,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surfaceAlt,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.primary, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        side: BorderSide(color: palette.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 70,
      indicatorColor: colors.primary.withValues(alpha: isDark ? 0.2 : 0.12),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? colors.primary : palette.textMuted,
        );
      }),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: palette.surfaceAlt,
      side: BorderSide(color: palette.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
