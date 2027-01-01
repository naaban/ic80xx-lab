import 'package:flutter/material.dart';

/// IC80XX-Lab palette — OLED-tuned dark electronics bench & crisp daylight paper.
class AppColors {
  AppColors._();

  // Brand (Light)
  static const Color primary = Color(0xFF0F766E);
  static const Color primarySoft = Color(0xFFE6F6F4);
  static const Color secondary = Color(0xFFB45309);
  static const Color secondarySoft = Color(0xFFFEF3C7);

  // Brand (Dark)
  static const Color darkPrimary = Color(0xFF2DD4BF);
  static const Color darkSecondary = Color(0xFFF59E0B);

  // Semantic signal colors
  static const Color success = Color(0xFF15803D);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
  static const Color info = Color(0xFF0369A1);

  // Light surfaces (calm engineering paper)
  static const Color lightBg = Color(0xFFF7F8FA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceCard = Color(0xFFF0F3F6);
  static const Color lightBorder = Color(0xFFE1E6EC);
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightTextMuted = Color(0xFF5B6778);

  // Dark surfaces (OLED precision instrument)
  static const Color darkBg = Color(0xFF0A0E13);
  static const Color darkSurface = Color(0xFF11171F);
  static const Color darkSurfaceCard = Color(0xFF18202B);
  static const Color darkBorder = Color(0xFF222E3D);
  static const Color darkText = Color(0xFFE8EEF5);
  static const Color darkTextMuted = Color(0xFF8B9BB0);

  // Oscilloscope / Logic Analyzer CRT bezel (always deep dark for contrast)
  static const Color scopeBg = Color(0xFF06090E);
  static const Color scopeGrid = Color(0xFF1A2533);

  /// Lightens saturated semantic accents on dark surfaces so foreground
  /// icons and badges maintain >= 0.18 relative luminance.
  static Color adaptForDark(Color color, {required bool isDark}) {
    if (!isDark) return color;
    if (color.computeLuminance() >= 0.24) return color;
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness(hsl.lightness.clamp(0.66, 0.78))
        .withSaturation((hsl.saturation * 0.90).clamp(0.45, 0.90))
        .toColor();
  }

  static Color fromHex(String hex, {Color fallback = primary}) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final parsed = int.tryParse('FF$cleaned', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return fallback;
  }
}
