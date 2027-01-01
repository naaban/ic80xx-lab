import 'package:flutter/material.dart';
import '../theme/brand_theme_extension.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_tokens.dart';
import '../tokens/app_typography.dart';

/// Calm hairline section container — eliminates heavy box-in-box nesting.
class InstrumentSection extends StatelessWidget {
  const InstrumentSection({
    super.key,
    this.title,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.showBottomDivider = true,
  });

  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool showBottomDivider;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: showBottomDivider
            ? Border(bottom: BorderSide(color: brand.border))
            : null,
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title!.toUpperCase(),
                      style: AppTypography.label.copyWith(
                        fontSize: 10.5,
                        letterSpacing: 1.0,
                        color: brand.textMuted,
                      ),
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
              const SizedBox(height: 10),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Horizontal tabular KPI readout strip separated by subtle vertical hairlines
/// (replaces 3 separate boxed MetricTiles).
class InlineSpecStrip extends StatelessWidget {
  const InlineSpecStrip({super.key, required this.items});

  final List<({String label, String value, Color? accent})> items;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Row(
      children: List.generate(items.length, (i) {
        final item = items[i];
        final color = item.accent != null
            ? AppColors.adaptForDark(item.accent!, isDark: brand.isDark)
            : brand.text;
        return Expanded(
          child: Container(
            padding: EdgeInsets.only(
              left: i == 0 ? 0 : 12,
              right: i == items.length - 1 ? 0 : 8,
            ),
            decoration: BoxDecoration(
              border: i == 0
                  ? null
                  : Border(left: BorderSide(color: brand.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    fontSize: 10,
                    letterSpacing: 0.7,
                    color: brand.textMuted,
                  ),
                ),
                const SizedBox(height: 3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item.value,
                    style: AppTypography.mono.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

/// Clean compact dropdown control replacing ragged wrapping chip walls.
class InstrumentDropdown<T> extends StatelessWidget {
  const InstrumentDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.labelBuilder,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<T> items;
  final String Function(T item) labelBuilder;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: AppTypography.label.copyWith(
            fontSize: 10,
            letterSpacing: 0.7,
            color: brand.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: brand.surfaceCard,
            borderRadius: AppRadius.brSm,
            border: Border.all(color: brand.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              dropdownColor: brand.surface,
              style: AppTypography.mono.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: brand.text,
              ),
              items: items
                  .map(
                    (it) => DropdownMenuItem<T>(
                      value: it,
                      child: Text(
                        labelBuilder(it),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Editorial callout with left accent bar — cleaner than fully bordered tinted boxes.
class AccentCallout extends StatelessWidget {
  const AccentCallout({
    super.key,
    required this.message,
    required this.color,
    this.title,
    this.onTap,
  });

  final String? title;
  final String message;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final fg = AppColors.adaptForDark(color, isDark: brand.isDark);
    final body = Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: fg.withValues(alpha: brand.isDark ? 0.08 : 0.05),
        border: Border(left: BorderSide(color: fg, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: AppTypography.titleMd.copyWith(
                fontSize: 13.5,
                color: brand.text,
              ),
            ),
            const SizedBox(height: 2),
          ],
          Text(
            message,
            style: AppTypography.bodySm.copyWith(color: brand.textMuted),
          ),
        ],
      ),
    );
    if (onTap == null) return body;
    return InkWell(onTap: onTap, child: body);
  }
}

/// Descriptor for a reusable config-driven menu / quick-launch item.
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

/// Clean human-crafted hairline list row (no bloated outer card border per row).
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
    return InkWell(
      onTap: item.onTap,
      borderRadius: AppRadius.brSm,
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: brand.border.withValues(alpha: 0.7)),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: brand.isDark ? 0.14 : 0.09),
                borderRadius: AppRadius.brSm,
              ),
              child: Icon(item.icon, size: 20, color: tint),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    item.title,
                    style: AppTypography.titleMd.copyWith(fontSize: 14.5),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    item.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm.copyWith(
                      fontSize: 12,
                      color: brand.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            if (item.badgeLabel != null) ...[
              const SizedBox(width: 6),
              Text(
                item.badgeLabel!,
                style: AppTypography.mono.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: tint,
                ),
              ),
            ],
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: brand.textMuted.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clean 2-column compact instrument grid without nested heavy borders.
class DynamicFeatureGrid extends StatelessWidget {
  const DynamicFeatureGrid({
    super.key,
    required this.items,
    required this.columns,
    this.childAspectRatio = 1.65,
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
        return Material(
          color: brand.surface,
          borderRadius: AppRadius.brSm,
          child: InkWell(
            borderRadius: AppRadius.brSm,
            onTap: item.onTap,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: AppRadius.brSm,
                border: Border.all(color: brand.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(item.icon, size: 19, color: tint),
                      const Spacer(),
                      Icon(
                        Icons.north_east_rounded,
                        size: 14,
                        color: brand.textMuted.withValues(alpha: 0.5),
                      ),
                    ],
                  ),
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleMd.copyWith(fontSize: 13.5),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Generic typed single-select control (supports clean horizontal strip).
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
            showCheckmark: false,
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

/// Clean underline tab strip for Calculator & sub-mode navigation.
class UnderlineTabStrip<T> extends StatelessWidget {
  const UnderlineTabStrip({
    super.key,
    required this.options,
    required this.selected,
    required this.labelBuilder,
    required this.onSelected,
  });

  final List<T> options;
  final T selected;
  final String Function(T option) labelBuilder;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: brand.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: options.map((opt) {
            final isSel = opt == selected;
            return InkWell(
              onTap: () => onSelected(opt),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: isSel ? brand.primary : Colors.transparent,
                      width: 2.2,
                    ),
                  ),
                ),
                child: Text(
                  labelBuilder(opt),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                    color: isSel ? brand.primary : brand.textMuted,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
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

/// Reusable crystal frequency selector using a compact horizontal strip.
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
        scrollable: true,
        options: presetsHz,
        selected: selectedHz,
        labelBuilder: formatMhz,
        onSelected: onChanged,
      );
}
