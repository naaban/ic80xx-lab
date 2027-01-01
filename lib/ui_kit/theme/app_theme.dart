import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_tokens.dart';
import 'brand_theme_extension.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light() => _build(BrandThemeExtension.light);
  static ThemeData dark() => _build(BrandThemeExtension.dark);

  static ThemeData _build(BrandThemeExtension ext) {
    final brightness = ext.isDark ? Brightness.dark : Brightness.light;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: ext.primary,
      onPrimary: ext.isDark ? AppColors.darkBg : Colors.white,
      secondary: ext.secondary,
      onSecondary: ext.isDark ? AppColors.darkBg : Colors.white,
      error: ext.signalFault,
      onError: ext.isDark ? AppColors.darkBg : Colors.white,
      surface: ext.surface,
      onSurface: ext.text,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: ext.bg,
      extensions: [ext],
      appBarTheme: AppBarTheme(
        backgroundColor: ext.bg,
        foregroundColor: ext.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: ext.text,
        ),
      ),
      cardTheme: CardThemeData(
        color: ext.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brMd,
          side: BorderSide(color: ext.border),
        ),
      ),
      dividerTheme: DividerThemeData(color: ext.border, thickness: 1, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ext.isDark ? ext.surfaceCard : ext.surface,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: AppRadius.brSm,
          borderSide: BorderSide(color: ext.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.brSm,
          borderSide: BorderSide(color: ext.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.brSm,
          borderSide: BorderSide(color: ext.primary, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: ext.surfaceCard,
        selectedColor: ext.primary.withValues(alpha: ext.isDark ? 0.24 : 0.14),
        checkmarkColor: ext.primary,
        labelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: ext.text,
        ),
        secondaryLabelStyle: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: ext.primary,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        side: BorderSide(color: ext.border),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.brSm),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: ext.primary,
        thumbColor: ext.primary,
        inactiveTrackColor: ext.border,
        trackHeight: 3,
      ),
    );
  }
}
