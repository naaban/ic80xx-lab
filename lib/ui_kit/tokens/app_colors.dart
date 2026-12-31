import 'package:flutter/material.dart';

/// IC80XX-Lab design system colors — Lab Teal + Signal Amber + Logic Green.
class AppColors {
  AppColors._();

  // Brand (Light)
  static const Color primary = Color(0xFF0F766E);
  static const Color primarySoft = Color(0xFFCCFBF1);
  static const Color secondary = Color(0xFFD97706);
  static const Color secondarySoft = Color(0xFFFEF3C7);

  // Brand (Dark)
  static const Color darkPrimary = Color(0xFF2DD4BF);
  static const Color darkSecondary = Color(0xFFFBBF24);

  // Semantic signal colors
  static const Color success = Color(0xFF16A34A);
  static const Color warning = Color(0xFFD97706);
  static const Color danger = Color(0xFFDC2626);
  static const Color info = Color(0xFF0284C7);

  // Light surfaces
  static const Color lightBg = Color(0xFFF4F7F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceCard = Color(0xFFEEF3F7);
  static const Color lightBorder = Color(0xFFD5E0E8);
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightTextMuted = Color(0xFF475569);

  // Dark surfaces
  static const Color darkBg = Color(0xFF0B1117);
  static const Color darkSurface = Color(0xFF121B24);
  static const Color darkSurfaceCard = Color(0xFF192430);
  static const Color darkBorder = Color(0xFF263544);
  static const Color darkText = Color(0xFFE6EDF3);
  static const Color darkTextMuted = Color(0xFF94A3B8);

  /// Lightens saturated semantic accents on dark surfaces so foreground
  /// icons and badges maintain >= 0.18 relative luminance.
  static Color adaptForDark(Color color, {required bool isDark}) {
    if (!isDark) return color;
    if (color.computeLuminance() >= 0.24) return color;
    final hsl = HSLColor.fromColor(color);
    return hsl
        .withLightness(hsl.lightness.clamp(0.66, 0.78))
        .withSaturation((hsl.saturation * 0.92).clamp(0.45, 0.90))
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
