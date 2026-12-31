import 'package:flutter/material.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/engine/mcs51_uart_engine.dart';

class UartLabScreen extends StatefulWidget {
  const UartLabScreen({super.key});

  @override
  State<UartLabScreen> createState() => _UartLabScreenState();
}

class _UartLabScreenState extends State<UartLabScreen> {
  double _crystalHz = 11059200;
  int _baud = 9600;
  bool _smod = false;
  int _txByte = 0x41; // 'A'

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final res = Mcs51UartEngine.solveMode1(
      crystalHz: _crystalHz,
      targetBaud: _baud,
      smod: _smod,
    );
    final frame = Mcs51UartEngine.buildFrame(_txByte);
    final matrix =
        Mcs51UartEngine.compareCrystals(targetBaud: _baud, smod: _smod);
    final showMatrix =
        FeatureFlagService.instance.isEnabled('uart_lab:baudErrorMatrix');

    return Scaffold(
      appBar: AppBar(title: const Text('UART & Baud Rate Lab')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: [
          Row(
            children: [
              Expanded(
                child: MetricTile(
                  label: 'TH1 Reload',
                  value:
                      '0x${res.th1Reload.toRadixString(16).toUpperCase().padLeft(2, '0')}',
                  subtitle: 'dec ${res.th1Reload}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MetricTile(
                  label: 'Actual Baud',
                  value: res.actualBaud.toStringAsFixed(0),
                  accent: res.isFramingSafe
                      ? AppColors.success
                      : AppColors.danger,
                  subtitle: '${res.errorPercent.toStringAsFixed(2)}% err',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (!res.isFramingSafe)
            WarningBanner(
              isFault: true,
              message:
                  'Framing error risk! |error| = ${res.errorPercent.abs().toStringAsFixed(2)}% (> 2%). Switch to 11.0592 MHz or enable SMOD=1.',
            ),
          const SizedBox(height: 10),
          LabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Crystal & Baud Settings',
                    style: AppTypography.titleMd),
                const SizedBox(height: 8),
                CrystalFrequencyPicker(
                  selectedHz: _crystalHz,
                  presetsHz: Mcs51UartEngine.commonCrystalsHz,
                  onChanged: (hz) => setState(() => _crystalHz = hz),
                ),
                const SizedBox(height: 8),
                OptionChipGroup<int>(
                  options: Mcs51UartEngine.standardBauds,
                  selected: _baud,
                  labelBuilder: (b) => '$b',
                  onSelected: (b) => setState(() => _baud = b),
                ),
                const SizedBox(height: 6),
                FilterChip(
                  label: Text('PCON.SMOD=${_smod ? 1 : 0}'),
                  selected: _smod,
                  onSelected: (v) => setState(() => _smod = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          LabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        "8N1 Frame: '${String.fromCharCode(_txByte)}' (0x${_txByte.toRadixString(16).toUpperCase().padLeft(2, '0')})",
                        style: AppTypography.titleMd,
                      ),
                    ),
                    Text(
                      '${res.bitTimeUs.toStringAsFixed(1)} µs/bit',
                      style: AppTypography.mono.copyWith(color: brand.infoColorFallback),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: frame.map((b) {
                      final col = b.level == 1
                          ? brand.signalHigh
                          : brand.secondary;
                      return Container(
                        width: 44,
                        margin: const EdgeInsets.only(right: 3),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: col.withValues(alpha: brand.isDark ? 0.18 : 0.12),
                          borderRadius: AppRadius.brSm,
                          border: Border.all(color: col.withValues(alpha: 0.6)),
                        ),
                        child: Column(
                          children: [
                            Text(b.label,
                                style: AppTypography.mono.copyWith(fontSize: 9.5)),
                            const SizedBox(height: 2),
                            Text('${b.level}',
                                style: AppTypography.mono.copyWith(
                                    fontWeight: FontWeight.w700, color: col)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [0x41, 0x4F, 0x4B, 0x55]
                      .map(
                        (v) => ActionChip(
                          label: Text("'${String.fromCharCode(v)}' 0x${v.toRadixString(16).toUpperCase()}"),
                          onPressed: () => setState(() => _txByte = v),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          if (showMatrix) ...[
            const SizedBox(height: 10),
            LabCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Crystal Comparison @ $_baud bps',
                      style: AppTypography.titleMd),
                  const SizedBox(height: 8),
                  ...matrix.map(
                    (r) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${(r.crystalHz / 1e6).toStringAsFixed(4)} MHz',
                              style: AppTypography.mono,
                            ),
                          ),
                          Text(
                            'TH1=0x${r.th1Reload.toRadixString(16).toUpperCase().padLeft(2, '0')}',
                            style: AppTypography.mono,
                          ),
                          const SizedBox(width: 10),
                          SignalBadge(
                            label: '${r.errorPercent.toStringAsFixed(2)}%',
                            color: r.isFramingSafe
                                ? AppColors.success
                                : AppColors.danger,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

extension on BrandThemeExtension {
  Color get infoColorFallback => signalInfo;
}
