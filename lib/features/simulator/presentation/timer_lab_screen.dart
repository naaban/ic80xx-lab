import 'package:flutter/material.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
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
    final showExt = FeatureFlagService.instance.isEnabled('timer_lab:externalCounter');
    final progress = _t.maxCount > 0 ? _t.currentCount / _t.maxCount : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Timer / Counter Lab')),
      body: ListView(
        children: [
          InstrumentSection(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InstrumentDropdown<int>(
                  label: 'Timer 0 Mode (TMOD M1:M0)',
                  value: _t.mode,
                  items: const [0, 1, 2, 3],
                  labelBuilder: (m) => switch (m) {
                    0 => 'Mode 0 — 13-bit (8192)',
                    1 => 'Mode 1 — 16-bit (65536)',
                    2 => 'Mode 2 — 8-bit Auto-Reload',
                    _ => 'Mode 3 — Split Dual 8-bit',
                  },
                  onChanged: (m) => setState(() => _t = _t.copyWith(mode: m)),
                ),
                const SizedBox(height: 14),
                InlineSpecStrip(
                  items: [
                    (label: 'TH0:TL0', value: '${_h2(_t.th)}:${_h2(_t.tl)}', accent: brand.primary),
                    (
                      label: 'TF0 Count',
                      value: '${_t.overflowCount}',
                      accent: _t.overflowFlag ? AppColors.danger : AppColors.success,
                    ),
                    (
                      label: 'Period',
                      value: '${_t.overflowPeriodUs.toStringAsFixed(1)} µs',
                      accent: null,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: AppRadius.brPill,
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: brand.surfaceCard,
                  ),
                ),
                if (_t.isGatedBlocked) ...[
                  const SizedBox(height: 10),
                  const AccentCallout(
                    color: AppColors.warning,
                    message: 'GATE=1 and INT0#=0 — hardware timer paused until INT0# returns HIGH.',
                  ),
                ],
              ],
            ),
          ),
          InstrumentSection(
            title: 'Control Flags (TCON / TMOD · 0x${_t.tmodNibble.toRadixString(16).toUpperCase()})',
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: SwitchListTile.adaptive(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('TR0 (Run)', style: TextStyle(fontSize: 13)),
                        value: _t.runFlag,
                        onChanged: (v) => setState(() => _t = _t.copyWith(runFlag: v)),
                      ),
                    ),
                    Expanded(
                      child: SwitchListTile.adaptive(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('GATE', style: TextStyle(fontSize: 13)),
                        value: _t.gate,
                        onChanged: (v) => setState(() => _t = _t.copyWith(gate: v)),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: SwitchListTile.adaptive(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('INT0# HIGH', style: TextStyle(fontSize: 13)),
                        value: _t.intPinHigh,
                        onChanged: (v) => setState(() => _t = _t.copyWith(intPinHigh: v)),
                      ),
                    ),
                    Expanded(
                      child: SwitchListTile.adaptive(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: const Text('C/T# Counter', style: TextStyle(fontSize: 13)),
                        value: _t.isCounter,
                        onChanged: (v) => setState(() => _t = _t.copyWith(isCounter: v)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          InstrumentSection(
            title: 'Reload & Step Clock',
            showBottomDivider: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SliderParameterControl(
                  label: 'TH0 Reload Value',
                  valueText: '0x${_h2(_t.th)} (${_t.th})',
                  value: _t.th.toDouble(),
                  min: 0,
                  max: 255,
                  onChanged: (v) => setState(() => _t = _t.copyWith(th: v.round())),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () => setState(() => _t = Mcs51TimerEngine.tick(_t, ticks: 1)),
                        child: const Text('+1 MC'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _t = Mcs51TimerEngine.tick(_t, ticks: 16)),
                        child: const Text('+16 MC'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () => setState(
                        () => _t = _t.copyWith(
                          tl: _t.mode == 2 ? _t.th : 0,
                          overflowFlag: false,
                          overflowCount: 0,
                        ),
                      ),
                      child: const Text('Clear'),
                    ),
                  ],
                ),
                if (showExt && _t.isCounter) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _t = Mcs51TimerEngine.tick(_t, ticks: 1, forceEdge: true)),
                      icon: const Icon(Icons.electric_bolt, size: 16),
                      label: const Text('Inject Falling Edge on T0 (P3.4)'),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  'Overflow Frequency: ${_t.overflowFrequencyHz.toStringAsFixed(1)} Hz',
                  style: AppTypography.mono.copyWith(fontSize: 11.5, color: brand.textMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
