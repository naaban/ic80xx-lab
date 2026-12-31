import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/engine/ic80xx_calculators.dart';

class _CalcTabDescriptor {
  const _CalcTabDescriptor({
    required this.id,
    required this.flagId,
    required this.label,
  });

  final int id;
  final String flagId;
  final String label;
}

class CalculatorsScreen extends StatefulWidget {
  const CalculatorsScreen({super.key});

  @override
  State<CalculatorsScreen> createState() => _CalculatorsScreenState();
}

class _CalculatorsScreenState extends State<CalculatorsScreen> {
  static const List<_CalcTabDescriptor> _registry = [
    _CalcTabDescriptor(id: 0, flagId: 'calculators:delayLoop', label: 'Delay Loop'),
    _CalcTabDescriptor(id: 1, flagId: 'calculators:baudSolver', label: 'TH/TL Reload'),
    _CalcTabDescriptor(id: 2, flagId: 'calculators:resetRC', label: 'RC Reset'),
    _CalcTabDescriptor(id: 3, flagId: 'calculators:ledBudget', label: 'LED Budget'),
    _CalcTabDescriptor(id: 4, flagId: 'calculators:bitAddress', label: 'Bit Addr'),
  ];

  int _tab = 0;
  double _crystalHz = 11059200;
  double _delayMs = 50;
  double _timerUs = 10000;
  int _timerMode = 1;
  double _resetR = 10000;
  double _resetCUf = 10;
  double _ledCount = 8;
  double _ledMa = 10;
  String _bitByteHex = '20';

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final flags = FeatureFlagService.instance;
    final tabs = _registry.where((t) => flags.isEnabled(t.flagId)).toList();
    final activeTab = tabs.any((t) => t.id == _tab)
        ? _tab
        : (tabs.isNotEmpty ? tabs.first.id : 0);

    return Scaffold(
      appBar: AppBar(title: const Text('Hardware Calculators')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: [
          if (tabs.isNotEmpty)
            OptionChipGroup<int>(
              scrollable: true,
              options: tabs.map((t) => t.id).toList(),
              selected: activeTab,
              labelBuilder: (id) => tabs.firstWhere((t) => t.id == id).label,
              onSelected: (id) => setState(() => _tab = id),
            ),
          const SizedBox(height: 12),
          if (activeTab == 0) _buildDelayLoop(brand),
          if (activeTab == 1) _buildTimerReload(),
          if (activeTab == 2) _buildRcReset(),
          if (activeTab == 3) _buildLedBudget(),
          if (activeTab == 4) _buildBitAddr(brand),
        ],
      ),
    );
  }

  Widget _buildDelayLoop(BrandThemeExtension brand) {
    final res = Ic80xxCalculators.solveDelayLoop(
      crystalHz: _crystalHz,
      targetMs: _delayMs,
    );
    return LabCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CrystalFrequencyPicker(
            selectedHz: _crystalHz,
            onChanged: (hz) => setState(() => _crystalHz = hz),
          ),
          const SizedBox(height: 10),
          SliderParameterControl(
            label: 'Target Delay',
            valueText: '${_delayMs.toStringAsFixed(1)} ms',
            value: _delayMs,
            min: 1,
            max: 140,
            onChanged: (v) => setState(() => _delayMs = v),
          ),
          Row(
            children: [
              Expanded(
                child: MetricTile(
                  label: 'Achieved',
                  value: '${res.actualMs.toStringAsFixed(2)} ms',
                  subtitle: '${res.errorPercent.toStringAsFixed(2)}% err',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MetricTile(
                  label: 'R2 / R3',
                  value: '${res.r2} / ${res.r3}',
                  accent: AppColors.secondary,
                  subtitle: '${res.machineCycles} MC',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: brand.surfaceCard,
              borderRadius: AppRadius.brSm,
            ),
            child: SelectableText(res.asmSnippet, style: AppTypography.mono),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: res.asmSnippet));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Copied ASM delay snippet')),
              );
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy ASM'),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerReload() {
    final res = Ic80xxCalculators.solveTimerReload(
      crystalHz: _crystalHz,
      targetUs: _timerUs,
      mode: _timerMode,
    );
    return LabCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CrystalFrequencyPicker(
            selectedHz: _crystalHz,
            onChanged: (hz) => setState(() => _crystalHz = hz),
          ),
          const SizedBox(height: 8),
          OptionChipGroup<int>(
            options: const [0, 1, 2],
            selected: _timerMode,
            labelBuilder: (m) => 'Mode $m',
            onSelected: (m) => setState(() => _timerMode = m),
          ),
          const SizedBox(height: 8),
          SliderParameterControl(
            label: 'Target Interval',
            valueText: '${_timerUs.toStringAsFixed(0)} µs',
            value: _timerUs,
            min: 50,
            max: 60000,
            onChanged: (v) => setState(() => _timerUs = v),
          ),
          Row(
            children: [
              Expanded(
                child: MetricTile(
                  label: 'THx : TLx',
                  value: '0x${res.thHex} : 0x${res.tlHex}',
                  subtitle: 'dec ${res.reloadValue}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MetricTile(
                  label: 'Actual Interval',
                  value: '${res.actualUs.toStringAsFixed(1)} µs',
                  accent: res.exceedsSingleOverflow
                      ? AppColors.danger
                      : AppColors.success,
                  subtitle: '${res.neededTicks} ticks',
                ),
              ),
            ],
          ),
          if (res.exceedsSingleOverflow) ...[
            const SizedBox(height: 8),
            const WarningBanner(
              message:
                  'Target exceeds single overflow! Switch to Mode 1 or use a software overflow counter.',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRcReset() {
    final res = Ic80xxCalculators.solveResetAndCrystal(
      crystalHz: _crystalHz,
      resistorOhm: _resetR,
      capacitorUf: _resetCUf,
      c1Pf: 33,
      c2Pf: 33,
    );
    return LabCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CrystalFrequencyPicker(
            selectedHz: _crystalHz,
            onChanged: (hz) => setState(() => _crystalHz = hz),
          ),
          const SizedBox(height: 8),
          SliderParameterControl(
            label: 'Pull-down R',
            valueText: '${(_resetR / 1000).toStringAsFixed(1)} kΩ',
            value: _resetR,
            min: 1000,
            max: 47000,
            onChanged: (v) => setState(() => _resetR = v),
          ),
          SliderParameterControl(
            label: 'Cap C',
            valueText: '${_resetCUf.toStringAsFixed(1)} µF',
            value: _resetCUf,
            min: 0.47,
            max: 47,
            onChanged: (v) => setState(() => _resetCUf = v),
          ),
          Row(
            children: [
              Expanded(
                child: MetricTile(
                  label: 'Reset Pulse',
                  value: '${res.pulseMsAboveThreshold.toStringAsFixed(1)} ms',
                  accent: res.meetsMinimumPulse
                      ? AppColors.success
                      : AppColors.danger,
                  subtitle: 'Active-HIGH RST',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MetricTile(
                  label: 'Crystal C_L',
                  value: '${res.loadCapPf.toStringAsFixed(1)} pF',
                  accent: AppColors.info,
                  subtitle: '2×33 pF + 5 pF stray',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const WarningBanner(
            message:
                '8051 RST (Pin 9) is Active-HIGH (capacitor to VCC, resistor to GND) — opposite of 8085/8086!',
          ),
        ],
      ),
    );
  }

  Widget _buildLedBudget() {
    final res = Ic80xxCalculators.solveLedBudget(
      vcc: 5.0,
      ledVf: 2.0,
      targetMa: _ledMa,
      activeLedCount: _ledCount.round(),
    );
    return LabCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SliderParameterControl(
            label: 'Target LED Current (VCC=5V, Vf=2V)',
            valueText: '${_ledMa.toStringAsFixed(1)} mA',
            value: _ledMa,
            min: 2,
            max: 20,
            onChanged: (v) => setState(() => _ledMa = v),
          ),
          SliderParameterControl(
            label: 'Active LEDs ON Simultaneously',
            valueText: '${_ledCount.round()}',
            value: _ledCount,
            min: 1,
            max: 16,
            divisions: 15,
            onChanged: (v) => setState(() => _ledCount = v),
          ),
          Row(
            children: [
              Expanded(
                child: MetricTile(
                  label: 'E12 Resistor',
                  value: '${res.e12ResistorOhm} Ω',
                  subtitle: '${res.actualCurrentMa.toStringAsFixed(1)} mA/pin',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: MetricTile(
                  label: 'Total Sink I_OL',
                  value: '${res.totalPackageCurrentMa.toStringAsFixed(1)} mA',
                  accent: res.packageWarning
                      ? AppColors.danger
                      : AppColors.success,
                  subtitle: '71 mA AT89C51 max',
                ),
              ),
            ],
          ),
          if (res.packageWarning || res.perPinWarning) ...[
            const SizedBox(height: 8),
            const WarningBanner(
              isFault: true,
              message:
                  'Exceeds recommended AT89C51 sink budget! Raise series resistor or add transistor/ULN2803 drivers.',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBitAddr(BrandThemeExtension brand) {
    final parsed = int.tryParse(
          _bitByteHex.replaceAll('0x', '').replaceAll('H', '').trim(),
          radix: 16,
        ) ??
        0x20;
    final info = Ic80xxCalculators.inspectBitAddress(parsed);
    final hex = info.inputByte.toRadixString(16).toUpperCase().padLeft(2, '0');
    return LabCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'Byte Address (Hex, e.g. 20, 2F, 80, 88, D0)',
            ),
            style: AppTypography.mono,
            onChanged: (v) => setState(() => _bitByteHex = v),
          ),
          const SizedBox(height: 10),
          SignalBadge(
            label: info.isBitAddressableByte
                ? '0x$hex IS BIT-ADDRESSABLE'
                : '0x$hex IS BYTE-ONLY',
            color: info.isBitAddressableByte
                ? AppColors.success
                : AppColors.warning,
          ),
          const SizedBox(height: 8),
          Text(info.note, style: AppTypography.bodySm),
          if (info.isBitAddressableByte) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: List.generate(8, (i) {
                final b = info.bitAddresses[i];
                final bHex = b.toRadixString(16).toUpperCase().padLeft(2, '0');
                return SignalBadge(
                  label: 'b$i → 0x$bHex',
                  color: brand.primary,
                );
              }),
            ),
          ],
        ],
      ),
    );
  }
}
