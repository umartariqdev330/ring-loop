import 'package:flutter/material.dart';

/// Clean Minimal Studio design tokens for both Light and Dark themes.
@immutable
class StudioPalette extends ThemeExtension<StudioPalette> {
  const StudioPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.borderStrong,
    required this.ink,
    required this.inkMuted,
    required this.inkSubtle,
    required this.indigo,
    required this.indigoSoft,
    required this.teal,
    required this.tealSoft,
    required this.amber,
    required this.amberSoft,
    required this.rose,
    required this.roseSoft,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color borderStrong;
  final Color ink;
  final Color inkMuted;
  final Color inkSubtle;
  final Color indigo;
  final Color indigoSoft;
  final Color teal;
  final Color tealSoft;
  final Color amber;
  final Color amberSoft;
  final Color rose;
  final Color roseSoft;

  LinearGradient get brandGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [indigo, teal],
  );

  static const StudioPalette light = StudioPalette(
    canvas: Color(0xFFF8FAFC),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF1F5F9),
    border: Color(0xFFE2E8F0),
    borderStrong: Color(0xFFCBD5E1),
    ink: Color(0xFF0F172A),
    inkMuted: Color(0xFF475569),
    inkSubtle: Color(0xFF94A3B8),
    indigo: Color(0xFF4F46E5),
    indigoSoft: Color(0xFFEEF2FF),
    teal: Color(0xFF0D9488),
    tealSoft: Color(0xFFCCFBF1),
    amber: Color(0xFFD97706),
    amberSoft: Color(0xFFFEF3C7),
    rose: Color(0xFFE11D48),
    roseSoft: Color(0xFFFFE4E6),
  );

  static const StudioPalette dark = StudioPalette(
    canvas: Color(0xFF0B1120),
    surface: Color(0xFF111827),
    surfaceMuted: Color(0xFF1E293B),
    border: Color(0xFF1E293B),
    borderStrong: Color(0xFF334155),
    ink: Color(0xFFF8FAFC),
    inkMuted: Color(0xFF94A3B8),
    inkSubtle: Color(0xFF64748B),
    indigo: Color(0xFF818CF8),
    indigoSoft: Color(0xFF1E1B4B),
    teal: Color(0xFF2DD4BF),
    tealSoft: Color(0xFF042F2E),
    amber: Color(0xFFFBBF24),
    amberSoft: Color(0xFF451A03),
    rose: Color(0xFFFB7185),
    roseSoft: Color(0xFF4C0519),
  );

  static StudioPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<StudioPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  StudioPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceMuted,
    Color? border,
    Color? borderStrong,
    Color? ink,
    Color? inkMuted,
    Color? inkSubtle,
    Color? indigo,
    Color? indigoSoft,
    Color? teal,
    Color? tealSoft,
    Color? amber,
    Color? amberSoft,
    Color? rose,
    Color? roseSoft,
  }) {
    return StudioPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      inkSubtle: inkSubtle ?? this.inkSubtle,
      indigo: indigo ?? this.indigo,
      indigoSoft: indigoSoft ?? this.indigoSoft,
      teal: teal ?? this.teal,
      tealSoft: tealSoft ?? this.tealSoft,
      amber: amber ?? this.amber,
      amberSoft: amberSoft ?? this.amberSoft,
      rose: rose ?? this.rose,
      roseSoft: roseSoft ?? this.roseSoft,
    );
  }

  @override
  StudioPalette lerp(ThemeExtension<StudioPalette>? other, double t) {
    if (other is! StudioPalette) return this;
    return StudioPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      inkSubtle: Color.lerp(inkSubtle, other.inkSubtle, t)!,
      indigo: Color.lerp(indigo, other.indigo, t)!,
      indigoSoft: Color.lerp(indigoSoft, other.indigoSoft, t)!,
      teal: Color.lerp(teal, other.teal, t)!,
      tealSoft: Color.lerp(tealSoft, other.tealSoft, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberSoft: Color.lerp(amberSoft, other.amberSoft, t)!,
      rose: Color.lerp(rose, other.rose, t)!,
      roseSoft: Color.lerp(roseSoft, other.roseSoft, t)!,
    );
  }
}
