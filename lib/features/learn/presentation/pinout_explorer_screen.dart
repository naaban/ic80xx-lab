import 'package:flutter/material.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../../simulator/domain/models/ic80xx_models.dart';
import '../domain/ic80xx_learn_data.dart';

class PinoutExplorerScreen extends StatefulWidget {
  const PinoutExplorerScreen({super.key});

  @override
  State<PinoutExplorerScreen> createState() => _PinoutExplorerScreenState();
}

class _PinoutExplorerScreenState extends State<PinoutExplorerScreen> {
  Mcs51Variant _variant = Mcs51Variant.ic8051;
  int _selectedPin = 39; // P0.0 classic highlight

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final pins = Ic80xxLearnData.dip40Pins(_variant);
    final selected = pins.firstWhere((p) => p.number == _selectedPin);
    final showTips =
        FeatureFlagService.instance.isEnabled('pinout_explorer:mistakesTip');

    return Scaffold(
      appBar: AppBar(title: const Text('DIP-40 Pinout Explorer')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: [
          OptionChipGroup<Mcs51Variant>(
            options: Mcs51Variant.values,
            selected: _variant,
            labelBuilder: (v) => v.label,
            onSelected: (v) => setState(() => _variant = v),
          ),
          const SizedBox(height: 12),
          LabCard(
            tintColor: selected.isActiveLow ? AppColors.danger : brand.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SignalBadge(
                      label: 'PIN ${selected.number}',
                      color: brand.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(selected.name, style: AppTypography.titleLg),
                    ),
                    SignalBadge(
                      label: selected.electricalType,
                      color: AppColors.info,
                    ),
                  ],
                ),
                if (selected.altFunction != '—') ...[
                  const SizedBox(height: 6),
                  Text(
                    'Alt: ${selected.altFunction}',
                    style: AppTypography.mono.copyWith(color: brand.secondary),
                  ),
                ],
                const SizedBox(height: 6),
                Text(selected.description, style: AppTypography.bodyMd),
                if (showTips) ...[
                  const SizedBox(height: 8),
                  WarningBanner(
                    message: 'Lab Tip: ${selected.mistakeTip}',
                    isFault: selected.number == 31 || selected.number >= 32 && selected.number <= 39,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          LabCard(
            padding: const EdgeInsets.all(10),
            child: Column(
              children: List.generate(20, (row) {
                final left = pins[row]; // 1..20
                final right = pins[39 - row]; // 40..21
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Expanded(child: _pinChip(left, isLeft: true)),
                      const SizedBox(width: 8),
                      Expanded(child: _pinChip(right, isLeft: false)),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pinChip(DipPinInfo pin, {required bool isLeft}) {
    final brand = context.brand;
    final selected = pin.number == _selectedPin;
    final fg = selected ? brand.primary : brand.text;
    return InkWell(
      borderRadius: AppRadius.brSm,
      onTap: () => setState(() => _selectedPin = pin.number),
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? brand.primary.withValues(alpha: brand.isDark ? 0.24 : 0.14)
              : brand.surfaceCard,
          borderRadius: AppRadius.brSm,
          border: Border.all(
            color: selected ? brand.primary : brand.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: isLeft
              ? [
                  Text(
                    pin.number.toString().padLeft(2, '0'),
                    style: AppTypography.mono.copyWith(
                      fontSize: 11,
                      color: brand.textMuted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      pin.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ),
                ]
              : [
                  Expanded(
                    child: Text(
                      pin.name,
                      maxLines: 1,
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    pin.number.toString().padLeft(2, '0'),
                    style: AppTypography.mono.copyWith(
                      fontSize: 11,
                      color: brand.textMuted,
                    ),
                  ),
                ],
        ),
      ),
    );
  }
}
