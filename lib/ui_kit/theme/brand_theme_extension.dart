import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';

class BrandThemeExtension extends ThemeExtension<BrandThemeExtension> {
  const BrandThemeExtension({
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.surfaceCard,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.primary,
    required this.secondary,
    required this.signalHigh,
    required this.signalFault,
    required this.signalInfo,
  });

  final bool isDark;
  final Color bg;
  final Color surface;
  final Color surfaceCard;
  final Color border;
  final Color text;
  final Color textMuted;
  final Color primary;
  final Color secondary;
  final Color signalHigh;
  final Color signalFault;
  final Color signalInfo;

  static const BrandThemeExtension light = BrandThemeExtension(
    isDark: false,
    bg: AppColors.lightBg,
    surface: AppColors.lightSurface,
    surfaceCard: AppColors.lightSurfaceCard,
    border: AppColors.lightBorder,
    text: AppColors.lightText,
    textMuted: AppColors.lightTextMuted,
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    signalHigh: AppColors.success,
    signalFault: AppColors.danger,
    signalInfo: AppColors.info,
  );

  static const BrandThemeExtension dark = BrandThemeExtension(
    isDark: true,
    bg: AppColors.darkBg,
    surface: AppColors.darkSurface,
    surfaceCard: AppColors.darkSurfaceCard,
    border: AppColors.darkBorder,
    text: AppColors.darkText,
    textMuted: AppColors.darkTextMuted,
    primary: AppColors.darkPrimary,
    secondary: AppColors.darkSecondary,
    signalHigh: Color(0xFF4ADE80),
    signalFault: Color(0xFFF87171),
    signalInfo: Color(0xFF38BDF8),
  );

  @override
  BrandThemeExtension copyWith({
    bool? isDark,
    Color? bg,
    Color? surface,
    Color? surfaceCard,
    Color? border,
    Color? text,
    Color? textMuted,
    Color? primary,
    Color? secondary,
    Color? signalHigh,
    Color? signalFault,
    Color? signalInfo,
  }) =>
      BrandThemeExtension(
        isDark: isDark ?? this.isDark,
        bg: bg ?? this.bg,
        surface: surface ?? this.surface,
        surfaceCard: surfaceCard ?? this.surfaceCard,
        border: border ?? this.border,
        text: text ?? this.text,
        textMuted: textMuted ?? this.textMuted,
        primary: primary ?? this.primary,
        secondary: secondary ?? this.secondary,
        signalHigh: signalHigh ?? this.signalHigh,
        signalFault: signalFault ?? this.signalFault,
        signalInfo: signalInfo ?? this.signalInfo,
      );

  @override
  BrandThemeExtension lerp(
    ThemeExtension<BrandThemeExtension>? other,
    double t,
  ) {
    if (other is! BrandThemeExtension) return this;
    return BrandThemeExtension(
      isDark: t < 0.5 ? isDark : other.isDark,
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceCard: Color.lerp(surfaceCard, other.surfaceCard, t)!,
      border: Color.lerp(border, other.border, t)!,
      text: Color.lerp(text, other.text, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      signalHigh: Color.lerp(signalHigh, other.signalHigh, t)!,
      signalFault: Color.lerp(signalFault, other.signalFault, t)!,
      signalInfo: Color.lerp(signalInfo, other.signalInfo, t)!,
    );
  }
}

extension BrandThemeContextX on BuildContext {
  BrandThemeExtension get brand =>
      Theme.of(this).extension<BrandThemeExtension>() ??
      BrandThemeExtension.light;
}
