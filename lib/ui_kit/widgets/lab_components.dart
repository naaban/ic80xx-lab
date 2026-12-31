import 'package:flutter/material.dart';
import '../theme/brand_theme_extension.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_tokens.dart';
import '../tokens/app_typography.dart';
import 'primitives.dart';

/// Descriptor for a reusable config-driven menu / quick-launch card.
class FeatureTileItem {
  const FeatureTileItem({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.onTap,
    this.badgeLabel,
  });

  final String id;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String? badgeLabel;
}

/// Reusable list tile card used across Learn, Lab, and Settings hubs.
class FeatureActionTile extends StatelessWidget {
  const FeatureActionTile({
    super.key,
    required this.item,
    this.tintCard = false,
  });

  final FeatureTileItem item;
  final bool tintCard;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final tint = AppColors.adaptForDark(item.color, isDark: brand.isDark);
    return LabCard(
      tintColor: tintCard ? item.color : null,
      onTap: item.onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tint.withValues(alpha: brand.isDark ? 0.18 : 0.10),
              borderRadius: AppRadius.brSm,
            ),
            child: Icon(item.icon, color: tint),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: AppTypography.titleMd),
                const SizedBox(height: 2),
                Text(
                  item.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style:
                      AppTypography.bodySm.copyWith(color: brand.textMuted),
                ),
              ],
            ),
          ),
          if (item.badgeLabel != null) ...[
            const SizedBox(width: 6),
            SignalBadge(label: item.badgeLabel!, color: item.color),
          ],
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: brand.textMuted),
        ],
      ),
    );
  }
}

/// Reusable responsive grid for dynamic config-driven cards.
class DynamicFeatureGrid extends StatelessWidget {
  const DynamicFeatureGrid({
    super.key,
    required this.items,
    required this.columns,
    this.childAspectRatio = 1.38,
  });

  final List<FeatureTileItem> items;
  final int columns;
  final double childAspectRatio;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns.clamp(1, 6),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: childAspectRatio,
      ),
      itemBuilder: (context, i) {
        final item = items[i];
        final tint = AppColors.adaptForDark(item.color, isDark: brand.isDark);
        return LabCard(
          onTap: item.onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(item.icon, size: 24, color: tint),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleMd.copyWith(fontSize: 13.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm.copyWith(
                      fontSize: 11.5,
                      color: brand.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Generic typed single-select chip group (reusable for crystals, modes, baud,
/// variants, themes, and calculator tabs).
class OptionChipGroup<T> extends StatelessWidget {
  const OptionChipGroup({
    super.key,
    required this.options,
    required this.selected,
    required this.labelBuilder,
    required this.onSelected,
    this.scrollable = false,
  });

  final List<T> options;
  final T selected;
  final String Function(T option) labelBuilder;
  final ValueChanged<T> onSelected;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final chips = options
        .map(
          (opt) => ChoiceChip(
            label: Text(labelBuilder(opt)),
            selected: opt == selected,
            onSelected: (_) => onSelected(opt),
          ),
        )
        .toList();

    if (scrollable) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: chips
              .map(
                (c) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: c,
                ),
              )
              .toList(),
        ),
      );
    }

    return Wrap(spacing: 6, runSpacing: 6, children: chips);
  }
}

/// Reusable labeled slider with monospace tabular readout.
class SliderParameterControl extends StatelessWidget {
  const SliderParameterControl({
    super.key,
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.divisions,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTypography.bodySm.copyWith(color: brand.textMuted),
              ),
            ),
            Text(
              valueText,
              style: AppTypography.mono.copyWith(
                fontWeight: FontWeight.w700,
                color: brand.primary,
              ),
            ),
          ],
        ),
        Slider(
          min: min,
          max: max,
          divisions: divisions,
          value: value.clamp(min, max),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// Reusable crystal frequency chip selector backed by a shared preset list.
class CrystalFrequencyPicker extends StatelessWidget {
  const CrystalFrequencyPicker({
    super.key,
    required this.selectedHz,
    required this.onChanged,
    this.presetsHz = defaultPresetsHz,
  });

  static const List<double> defaultPresetsHz = [
    11059200,
    12000000,
    16000000,
    24000000,
  ];

  final double selectedHz;
  final ValueChanged<double> onChanged;
  final List<double> presetsHz;

  static String formatMhz(double hz) {
    final mhz = hz / 1e6;
    final hasFrac = (mhz - mhz.roundToDouble()).abs() > 0.001;
    return hasFrac
        ? '${mhz.toStringAsFixed(4)} MHz'
        : '${mhz.toStringAsFixed(0)} MHz';
  }

  @override
  Widget build(BuildContext context) => OptionChipGroup<double>(
        options: presetsHz,
        selected: selectedHz,
        labelBuilder: formatMhz,
        onSelected: onChanged,
      );
}
