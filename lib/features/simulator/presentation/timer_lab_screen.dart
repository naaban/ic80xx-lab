import 'package:flutter/material.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/engine/mcs51_timer_engine.dart';

class TimerLabScreen extends StatefulWidget {
  const TimerLabScreen({super.key});

  @override
  State<TimerLabScreen> createState() => _TimerLabScreenState();
}

class _TimerLabScreenState extends State<TimerLabScreen> {
  TimerState _t = const TimerState(
    timerIndex: 0,
    mode: 2,
    gate: false,
    isCounter: false,
    runFlag: true,
    intPinHigh: true,
    th: 0xFD,
    tl: 0xFD,
    overflowFlag: false,
    overflowCount: 0,
    crystalHz: 11059200,
  );

  String _h2(int v) => (v & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final showExt =
        FeatureFlagService.instance.isEnabled('timer_lab:externalCounter');
    final progress = _t.maxCount > 0 ? _t.currentCount / _t.maxCount : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Timer / Counter Lab')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: [
          LabCard(
            tintColor: brand.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_t.modeLabel, style: AppTypography.titleMd),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: MetricTile(
                        label: 'TH0 / TL0',
                        value: '0x${_h2(_t.th)} : 0x${_h2(_t.tl)}',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MetricTile(
                        label: 'Overflows (TF0)',
                        value: '${_t.overflowCount}',
                        accent: _t.overflowFlag
                            ? AppColors.danger
                            : AppColors.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 10,
                  borderRadius: AppRadius.brPill,
                ),
                const SizedBox(height: 8),
                Text(
                  'TMOD Nibble: 0x${_t.tmodNibble.toRadixString(16).toUpperCase()}  ·  Overflow Period: ${_t.overflowPeriodUs.toStringAsFixed(2)} µs (${_t.overflowFrequencyHz.toStringAsFixed(1)} Hz)',
                  style: AppTypography.mono.copyWith(fontSize: 11.5),
                ),
              ],
            ),
          ),
          if (_t.isGatedBlocked) ...[
            const SizedBox(height: 8),
            const WarningBanner(
              message: 'GATE=1 and INT0#=0! Hardware timer is paused until INT0# returns HIGH.',
            ),
          ],
          const SizedBox(height: 10),
          LabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TMOD Mode & Control Bits',
                    style: AppTypography.titleMd),
                const SizedBox(height: 8),
                OptionChipGroup<int>(
                  options: const [0, 1, 2, 3],
                  selected: _t.mode,
                  labelBuilder: (m) => 'Mode $m',
                  onSelected: (m) => setState(() => _t = _t.copyWith(mode: m)),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    FilterChip(
                      label: Text('TR0=${_t.runFlag ? 1 : 0}'),
                      selected: _t.runFlag,
                      onSelected: (v) => setState(() => _t = _t.copyWith(runFlag: v)),
                    ),
                    FilterChip(
                      label: Text('GATE=${_t.gate ? 1 : 0}'),
                      selected: _t.gate,
                      onSelected: (v) => setState(() => _t = _t.copyWith(gate: v)),
                    ),
                    FilterChip(
                      label: Text('INT0#=${_t.intPinHigh ? 1 : 0}'),
                      selected: _t.intPinHigh,
                      onSelected: (v) =>
                          setState(() => _t = _t.copyWith(intPinHigh: v)),
                    ),
                    FilterChip(
                      label: Text('C/T#=${_t.isCounter ? 'Counter' : 'Timer'}'),
                      selected: _t.isCounter,
                      onSelected: (v) =>
                          setState(() => _t = _t.copyWith(isCounter: v)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SliderParameterControl(
                  label: 'TH0 Reload',
                  valueText: '0x${_h2(_t.th)} (${_t.th})',
                  value: _t.th.toDouble(),
                  min: 0,
                  max: 255,
                  onChanged: (v) =>
                      setState(() => _t = _t.copyWith(th: v.round())),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilledButton(
                      onPressed: () => setState(
                          () => _t = Mcs51TimerEngine.tick(_t, ticks: 1)),
                      child: const Text('+1 MC'),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(
                          () => _t = Mcs51TimerEngine.tick(_t, ticks: 16)),
                      child: const Text('+16 MC'),
                    ),
                    if (showExt && _t.isCounter)
                      OutlinedButton.icon(
                        onPressed: () => setState(() => _t =
                            Mcs51TimerEngine.tick(_t,
                                ticks: 1, forceEdge: true)),
                        icon: const Icon(Icons.electric_bolt, size: 16),
                        label: const Text('Pulse T0 Pin'),
                      ),
                    OutlinedButton(
                      onPressed: () => setState(
                        () => _t = _t.copyWith(
                          tl: _t.mode == 2 ? _t.th : 0,
                          overflowFlag: false,
                          overflowCount: 0,
                        ),
                      ),
                      child: const Text('Clear TF0'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
