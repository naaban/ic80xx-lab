import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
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
    _CalcTabDescriptor(id: 0, flagId: 'calculators:delayLoop', label: 'Delay'),
    _CalcTabDescriptor(id: 1, flagId: 'calculators:baudSolver', label: 'TH/TL'),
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
      appBar: AppBar(title: const Text('Calculators')),
      body: Column(
        children: [
          if (tabs.isNotEmpty)
            UnderlineTabStrip<int>(
              options: tabs.map((t) => t.id).toList(),
              selected: activeTab,
              labelBuilder: (id) => tabs.firstWhere((t) => t.id == id).label,
              onSelected: (id) => setState(() => _tab = id),
            ),
          Expanded(
            child: ListView(
              children: [
                if (activeTab == 0) _buildDelayLoop(brand),
                if (activeTab == 1) _buildTimerReload(),
                if (activeTab == 2) _buildRcReset(),
                if (activeTab == 3) _buildLedBudget(),
                if (activeTab == 4) _buildBitAddr(brand),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _crystalDropdown() => InstrumentDropdown<double>(
        label: 'Oscillator (XTAL)',
        value: _crystalHz,
        items: CrystalFrequencyPicker.defaultPresetsHz,
        labelBuilder: CrystalFrequencyPicker.formatMhz,
        onChanged: (hz) => setState(() => _crystalHz = hz),
      );

  Widget _buildDelayLoop(BrandThemeExtension brand) {
    final res = Ic80xxCalculators.solveDelayLoop(
      crystalHz: _crystalHz,
      targetMs: _delayMs,
    );
    return InstrumentSection(
      showBottomDivider: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _crystalDropdown(),
          const SizedBox(height: 14),
          SliderParameterControl(
            label: 'Target Delay',
            valueText: '${_delayMs.toStringAsFixed(1)} ms',
            value: _delayMs,
            min: 1,
            max: 140,
            onChanged: (v) => setState(() => _delayMs = v),
          ),
          const SizedBox(height: 10),
          InlineSpecStrip(
            items: [
              (label: 'Actual', value: '${res.actualMs.toStringAsFixed(2)} ms', accent: brand.primary),
              (label: 'Error', value: '${res.errorPercent.toStringAsFixed(2)}%', accent: null),
              (label: 'R2 / R3', value: '${res.r2} / ${res.r3}', accent: AppColors.secondary),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.scopeBg,
              borderRadius: AppRadius.brSm,
              border: Border.all(color: brand.border),
            ),
            child: SelectableText(
              res.asmSnippet,
              style: AppTypography.mono.copyWith(color: const Color(0xFFE2E8F0)),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: res.asmSnippet));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Copied ASM delay snippet')),
              );
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy Assembly'),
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
    return InstrumentSection(
      showBottomDivider: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _crystalDropdown()),
              const SizedBox(width: 10),
              Expanded(
                child: InstrumentDropdown<int>(
                  label: 'Timer Mode',
                  value: _timerMode,
                  items: const [0, 1, 2],
                  labelBuilder: (m) => 'Mode $m',
                  onChanged: (m) => setState(() => _timerMode = m),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SliderParameterControl(
            label: 'Target Interval',
            valueText: '${_timerUs.toStringAsFixed(0)} µs',
            value: _timerUs,
            min: 50,
            max: 60000,
            onChanged: (v) => setState(() => _timerUs = v),
          ),
          const SizedBox(height: 10),
          InlineSpecStrip(
            items: [
              (label: 'THx:TLx', value: '0x${res.thHex}:${res.tlHex}', accent: AppColors.darkPrimary),
              (label: 'Ticks', value: '${res.neededTicks}', accent: null),
              (
                label: 'Actual',
                value: '${res.actualUs.toStringAsFixed(1)} µs',
                accent: res.exceedsSingleOverflow ? AppColors.danger : AppColors.success,
              ),
            ],
          ),
          if (res.exceedsSingleOverflow) ...[
            const SizedBox(height: 12),
            const AccentCallout(
              color: AppColors.warning,
              message: 'Exceeds single overflow — switch to Mode 1 or add a software overflow counter.',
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
    return InstrumentSection(
      showBottomDivider: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _crystalDropdown(),
          const SizedBox(height: 14),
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
          const SizedBox(height: 10),
          InlineSpecStrip(
            items: [
              (
                label: 'RST Pulse',
                value: '${res.pulseMsAboveThreshold.toStringAsFixed(1)} ms',
                accent: res.meetsMinimumPulse ? AppColors.success : AppColors.danger,
              ),
              (label: 'C_L', value: '${res.loadCapPf.toStringAsFixed(1)} pF', accent: AppColors.info),
            ],
          ),
          const SizedBox(height: 12),
          const AccentCallout(
            color: AppColors.warning,
            message: '8051 RST (Pin 9) is Active-HIGH (C to VCC, R to GND) — opposite of 8085/8086.',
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
    return InstrumentSection(
      showBottomDivider: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SliderParameterControl(
            label: 'LED Current (VCC=5V, Vf=2V)',
            valueText: '${_ledMa.toStringAsFixed(1)} mA',
            value: _ledMa,
            min: 2,
            max: 20,
            onChanged: (v) => setState(() => _ledMa = v),
          ),
          SliderParameterControl(
            label: 'Active LEDs ON',
            valueText: '${_ledCount.round()}',
            value: _ledCount,
            min: 1,
            max: 16,
            divisions: 15,
            onChanged: (v) => setState(() => _ledCount = v),
          ),
          const SizedBox(height: 10),
          InlineSpecStrip(
            items: [
              (label: 'E12 R', value: '${res.e12ResistorOhm} Ω', accent: null),
              (label: 'Per Pin', value: '${res.actualCurrentMa.toStringAsFixed(1)} mA', accent: null),
              (
                label: 'Total I_OL',
                value: '${res.totalPackageCurrentMa.toStringAsFixed(1)} mA',
                accent: res.packageWarning ? AppColors.danger : AppColors.success,
              ),
            ],
          ),
          if (res.packageWarning || res.perPinWarning) ...[
            const SizedBox(height: 12),
            const AccentCallout(
              color: AppColors.danger,
              message: 'Exceeds AT89C51 71 mA package sink budget — raise R or use ULN2803 drivers.',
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
    return InstrumentSection(
      showBottomDivider: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            decoration: const InputDecoration(
              labelText: 'Byte Address (Hex: 20, 2F, 80, 88, D0)',
            ),
            style: AppTypography.mono,
            onChanged: (v) => setState(() => _bitByteHex = v),
          ),
          const SizedBox(height: 12),
          AccentCallout(
            title: info.isBitAddressableByte
                ? '0x$hex — Bit-Addressable'
                : '0x$hex — Byte-Only',
            color: info.isBitAddressableByte ? AppColors.success : AppColors.warning,
            message: info.note,
          ),
          if (info.isBitAddressableByte) ...[
            const SizedBox(height: 12),
            ...List.generate(8, (i) {
              final b = info.bitAddresses[i];
              final bHex = b.toRadixString(16).toUpperCase().padLeft(2, '0');
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: brand.border.withValues(alpha: 0.5))),
                ),
                child: Row(
                  children: [
                    Text('Bit $i', style: AppTypography.mono),
                    const Spacer(),
                    Text('0x$bHex', style: AppTypography.mono.copyWith(color: brand.primary, fontWeight: FontWeight.w700)),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
