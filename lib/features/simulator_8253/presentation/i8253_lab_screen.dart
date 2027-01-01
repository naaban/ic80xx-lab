import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../learn/domain/i8253_learn_data.dart';
import '../domain/i8253_engine.dart';

enum _I8253Tab { controlWord, waveforms, dip24 }

class I8253LabScreen extends StatefulWidget {
  const I8253LabScreen({super.key});

  @override
  State<I8253LabScreen> createState() => _I8253LabScreenState();
}

class _I8253LabScreenState extends State<I8253LabScreen> {
  _I8253Tab _tab = _I8253Tab.controlWord;
  int _counter = 0;
  int _rwMode = 3; // LSB then MSB
  int _mode = 3; // Square wave
  bool _bcd = false;
  int _countN = 5;
  double _clkMHz = 1.193182; // Classic PC PIT reference clock!

  String _h2(int v) =>
      '${(v & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0')}H';
  String _b8(int v) => (v & 0xFF).toRadixString(2).padLeft(8, '0');

  int get _cw => I8253Engine.buildControlWord(
        counterSelect: _counter,
        rwMode: _rwMode,
        mode: _mode,
        bcd: _bcd,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('8253 / 8254 PIT Lab')),
      body: Column(
        children: [
          UnderlineTabStrip<_I8253Tab>(
            options: _I8253Tab.values,
            selected: _tab,
            labelBuilder: (t) => switch (t) {
              _I8253Tab.controlWord => 'Control Word',
              _I8253Tab.waveforms => 'Waveforms',
              _I8253Tab.dip24 => 'DIP-24 Pins',
            },
            onSelected: (t) => setState(() => _tab = t),
          ),
          Expanded(
            child: switch (_tab) {
              _I8253Tab.controlWord => _buildControlWordTab(),
              _I8253Tab.waveforms => _buildWaveformsTab(),
              _I8253Tab.dip24 => _buildDip24Tab(),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildControlWordTab() {
    final brand = context.brand;
    final decoded = I8253Engine.decodeControlWord(_cw);
    final effN = I8253Engine.effectiveCount(_countN, bcd: _bcd);
    final outHz = I8253Engine.outputFrequencyHz(
      clkHz: _clkMHz * 1e6,
      loadValue: _countN,
      bcd: _bcd,
    );
    final modeInfo = I8253Engine.modes[_mode.clamp(0, 5)];
    final duty = I8253Engine.mode3Duty(effN);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        InstrumentSection(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InlineSpecStrip(
                items: [
                  (label: 'CW Hex', value: _h2(_cw), accent: brand.primary),
                  (label: 'Binary', value: _b8(_cw), accent: brand.secondary),
                  (
                    label: 'f_OUT',
                    value: outHz >= 1000
                        ? '${(outHz / 1000).toStringAsFixed(2)} kHz'
                        : '${outHz.toStringAsFixed(1)} Hz',
                    accent: AppColors.success,
                  ),
                ],
              ),
              if (decoded.warning != null) ...[
                const SizedBox(height: 8),
                AccentCallout(
                  title: '8253 / 8254 Notice',
                  message: decoded.warning!,
                  color: AppColors.warning,
                ),
              ],
            ],
          ),
        ),
        InstrumentSection(
          title: 'Control Word Builder (A1=1, A0=1)',
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InstrumentDropdown<int>(
                label: 'Counter Select (SC1:SC0)',
                value: _counter,
                items: const [0, 1, 2, 3],
                labelBuilder: (c) => c == 3
                    ? 'SC=11 (Illegal on 8253 / Read-Back 8254)'
                    : 'Counter $c',
                onChanged: (c) => setState(() => _counter = c),
              ),
              const SizedBox(height: 10),
              InstrumentDropdown<int>(
                label: 'Read/Write Mode (RW1:RW0)',
                value: _rwMode,
                items: const [0, 1, 2, 3],
                labelBuilder: (rw) => switch (rw) {
                  0 => '00 — Counter Latch Cmd',
                  1 => '01 — LSB Only',
                  2 => '10 — MSB Only',
                  _ => '11 — LSB then MSB',
                },
                onChanged: (rw) => setState(() => _rwMode = rw),
              ),
              const SizedBox(height: 10),
              InstrumentDropdown<int>(
                label: 'Operating Mode (M2:M1:M0)',
                value: _mode,
                items: const [0, 1, 2, 3, 4, 5],
                labelBuilder: (m) => I8253Engine.modes[m].name,
                onChanged: (m) => setState(() => _mode = m),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('BCD Counting (D0 = 1)'),
                subtitle: Text(_bcd
                    ? '4-decade BCD (0000 = 10000)'
                    : '16-bit Binary (0000H = 65536)'),
                value: _bcd,
                onChanged: (v) => setState(() => _bcd = v),
              ),
              SliderParameterControl(
                label: 'Count Divisor N (0 = max roll)',
                valueText: _countN == 0
                    ? '0 (eff $effN)'
                    : '$_countN (0x${_countN.toRadixString(16).toUpperCase()})',
                value: _countN.toDouble().clamp(0, 16),
                min: 0,
                max: 16,
                divisions: 16,
                onChanged: (v) => setState(() => _countN = v.round()),
              ),
              if ((_mode == 2 || _mode == 3) && _countN == 1) ...[
                const SizedBox(height: 6),
                const AccentCallout(
                  title: 'Illegal Count N = 1',
                  message:
                      'Intel 8253/8254 forbids N=1 in Mode 2 and Mode 3 (minimum valid divisor is 2).',
                  color: AppColors.danger,
                ),
              ],
              SliderParameterControl(
                label: 'CLK Frequency',
                valueText: '${_clkMHz.toStringAsFixed(3)} MHz',
                value: _clkMHz,
                min: 0.5,
                max: 2.6,
                divisions: 21,
                onChanged: (v) => setState(() => _clkMHz = v),
              ),
              const SizedBox(height: 8),
              AccentCallout(
                title: modeInfo.name,
                message:
                    '${modeInfo.summary} ${modeInfo.gateNote}'
                    '${_mode == 3 ? " Duty: ${duty.highCycles}H/${duty.lowCycles}L (${duty.dutyPct.toStringAsFixed(1)}%)." : ""}',
                color: brand.secondary,
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    final asm =
                        'MVI A, ${_h2(_cw)}\nOUT 43H ; 8253 CW\nMVI A, ${_h2(effN & 0xFF)}\nOUT ${(0x40 + _counter).toRadixString(16).toUpperCase()}H ; LSB';
                    Clipboard.setData(ClipboardData(text: asm));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('8253 init ASM copied')),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy Init ASM'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWaveformsTab() {
    final brand = context.brand;
    final n = _countN < 2 ? 5 : _countN.clamp(2, 10);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        InstrumentSection(
          title: 'Modes 0–5 Output Waveforms (N = $n)',
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          showBottomDivider: false,
          child: Column(
            children: [
              SliderParameterControl(
                label: 'Preview Divisor N',
                valueText: '$n cycles',
                value: n.toDouble(),
                min: 2,
                max: 10,
                divisions: 8,
                onChanged: (v) => setState(() => _countN = v.round()),
              ),
              const SizedBox(height: 8),
              ...I8253Engine.modes.map((m) {
                final samples =
                    I8253Engine.simulateWaveform(mode: m.mode, countN: n, samples: 16);
                final active = m.mode == _mode;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    onTap: () => setState(() => _mode = m.mode),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: brand.surfaceCard,
                        border: Border.all(
                          color: active ? brand.primary : brand.border,
                          width: active ? 1.5 : 1,
                        ),
                        borderRadius: AppRadius.brSm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.name,
                            style: AppTypography.mono.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: active ? brand.primary : brand.text,
                            ),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            height: 36,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _PitWavePainter(
                                samples: samples,
                                color: active
                                    ? AppColors.adaptForDark(AppColors.success, isDark: brand.isDark)
                                    : brand.secondary,
                                gridColor: brand.border,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDip24Tab() {
    final brand = context.brand;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: I8253LearnData.dip24Pins
          .map(
            (pin) => Container(
              padding: const EdgeInsets.symmetric(vertical: 7),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: brand.border)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 44,
                    child: Text(
                      'P${pin.number.toString().padLeft(2, '0')}',
                      style: AppTypography.mono.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: brand.primary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              pin.name,
                              style: AppTypography.mono.copyWith(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              pin.electricalType,
                              style: AppTypography.label.copyWith(
                                fontSize: 10.5,
                                color: brand.textMuted,
                              ),
                            ),
                          ],
                        ),
                        Text(pin.description, style: AppTypography.bodySm),
                        Text(
                          pin.mistakeTip,
                          style: AppTypography.bodySm.copyWith(
                            fontSize: 11.5,
                            color: AppColors.adaptForDark(
                              AppColors.warning,
                              isDark: brand.isDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class _PitWavePainter extends CustomPainter {
  _PitWavePainter({
    required this.samples,
    required this.color,
    required this.gridColor,
  });

  final List<int> samples;
  final Color color;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.isEmpty) return;
    final step = size.width / samples.length;
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 0.7;
    for (var i = 0; i <= samples.length; i++) {
      final x = i * step;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    final wavePaint = Paint()
      ..color = color
      ..strokeWidth = 2.1
      ..style = PaintingStyle.stroke;
    final path = Path();
    double yFor(int v) => v == 1 ? 5 : size.height - 5;

    path.moveTo(0, yFor(samples.first));
    for (var i = 0; i < samples.length; i++) {
      final x0 = i * step;
      final x1 = (i + 1) * step;
      final y = yFor(samples[i]);
      if (i > 0 && samples[i] != samples[i - 1]) {
        path.lineTo(x0, y);
      }
      path.lineTo(x1, y);
    }
    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(covariant _PitWavePainter old) =>
      old.samples != samples || old.color != color || old.gridColor != gridColor;
}
