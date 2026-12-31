import 'package:flutter/material.dart';
import '../theme/brand_theme_extension.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_tokens.dart';
import '../tokens/app_typography.dart';

class LabCard extends StatelessWidget {
  const LabCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.space3),
    this.onTap,
    this.tintColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? tintColor;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final adapted = tintColor != null
        ? AppColors.adaptForDark(tintColor!, isDark: brand.isDark)
        : null;
    final bg = adapted != null
        ? Color.alphaBlend(
            adapted.withValues(alpha: brand.isDark ? 0.11 : 0.06),
            brand.surface,
          )
        : brand.surface;
    final borderColor = adapted != null
        ? adapted.withValues(alpha: brand.isDark ? 0.45 : 0.35)
        : brand.border.withValues(alpha: brand.isDark ? 0.9 : 0.72);

    final content = Ink(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.brMd,
        border: Border.all(color: borderColor),
      ),
      child: Padding(padding: padding, child: child),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      borderRadius: AppRadius.brMd,
      child: InkWell(
        borderRadius: AppRadius.brMd,
        onTap: onTap,
        child: content,
      ),
    );
  }
}

class SignalBadge extends StatelessWidget {
  const SignalBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final fg = AppColors.adaptForDark(color, isDark: brand.isDark);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: brand.isDark ? 0.16 : 0.10),
        borderRadius: AppRadius.brSm,
        border: Border.all(color: fg.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.tabular.copyWith(fontSize: 11, color: fg),
          ),
        ],
      ),
    );
  }
}

class RegisterBitStrip extends StatelessWidget {
  const RegisterBitStrip({
    super.key,
    required this.title,
    required this.value,
    required this.bitLabels,
    this.changedMask = 0,
    this.onBitToggle,
  });

  final String title;
  final int value;
  final List<String> bitLabels;
  final int changedMask;
  final ValueChanged<int>? onBitToggle;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final hex = value.toRadixString(16).toUpperCase().padLeft(2, '0');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(title, style: AppTypography.titleMd),
            ),
            Text(
              '0x$hex  (${value.toRadixString(2).padLeft(8, '0')}B)',
              style: AppTypography.mono.copyWith(color: brand.primary),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: List.generate(8, (index) {
            final bit = 7 - index;
            final isSet = ((value >> bit) & 1) == 1;
            final changed = ((changedMask >> bit) & 1) == 1;
            final activeColor = changed
                ? brand.secondary
                : isSet
                    ? brand.primary
                    : brand.textMuted;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: index == 7 ? 0 : 3),
                child: InkWell(
                  borderRadius: AppRadius.brSm,
                  onTap: onBitToggle == null ? null : () => onBitToggle!(bit),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: isSet
                          ? activeColor.withValues(alpha: brand.isDark ? 0.24 : 0.14)
                          : brand.surfaceCard,
                      borderRadius: AppRadius.brSm,
                      border: Border.all(
                        color: changed
                            ? brand.secondary
                            : isSet
                                ? activeColor
                                : brand.border,
                        width: changed ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          bitLabels[index],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.label.copyWith(
                            fontSize: 9.5,
                            color: brand.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isSet ? '1' : '0',
                          style: AppTypography.mono.copyWith(
                            fontWeight: FontWeight.w700,
                            color: isSet ? activeColor : brand.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({
    super.key,
    required this.label,
    required this.value,
    this.accent,
    this.subtitle,
  });

  final String label;
  final String value;
  final Color? accent;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final fg = accent != null
        ? AppColors.adaptForDark(accent!, isDark: brand.isDark)
        : brand.primary;
    return LabCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.label.copyWith(color: brand.textMuted),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.mono.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySm.copyWith(
                fontSize: 11,
                color: brand.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.space2),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: AppTypography.titleMd),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: brand.textMuted),
            const SizedBox(height: AppSpacing.space3),
            Text(title, style: AppTypography.titleLg, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.space2),
            Text(
              message,
              style: AppTypography.bodyMd.copyWith(color: brand.textMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class WarningBanner extends StatelessWidget {
  const WarningBanner({
    super.key,
    required this.message,
    this.isFault = false,
  });

  final String message;
  final bool isFault;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final raw = isFault ? AppColors.danger : AppColors.warning;
    final fg = AppColors.adaptForDark(raw, isDark: brand.isDark);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: brand.isDark ? 0.14 : 0.08),
        borderRadius: AppRadius.brSm,
        border: Border.all(color: fg.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isFault ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
            size: 18,
            color: fg,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodySm.copyWith(color: brand.text),
            ),
          ),
        ],
      ),
    );
  }
}
