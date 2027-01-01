import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/feature_flags/feature_flag_service.dart';
import '../../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../../ui_kit/tokens/app_colors.dart';
import '../../../../ui_kit/tokens/app_tokens.dart';
import '../../../../ui_kit/tokens/app_typography.dart';
import '../../../../ui_kit/widgets/lab_components.dart';
import '../../domain/models/virtual_bench_models.dart';
import '../simulator_providers.dart';

/// Interactive Virtual Hardware Bench supporting LEDs + Switches, 16×2 HD44780 LCD,
/// Multiplexed 7-Segment (CA/CC), 4×4 Matrix Keypad, Stepper Motor, and UART Terminal.
class VirtualBenchPanel extends StatefulWidget {
  const VirtualBenchPanel({
    super.key,
    required this.state,
    required this.ctrl,
  });

  final AsmLabState state;
  final AsmLabController ctrl;

  @override
  State<VirtualBenchPanel> createState() => _VirtualBenchPanelState();
}

class _VirtualBenchPanelState extends State<VirtualBenchPanel> {
  int _benchTab = 0;
  final TextEditingController _uartRxCtrl = TextEditingController();

  @override
  void dispose() {
    _uartRxCtrl.dispose();
    super.dispose();
  }

  String _h2(int v) =>
      (v & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final flags = FeatureFlagService.instance;
    final tabs = <(int, String)>[
      (0, 'LEDs & I/O'),
      if (flags.isEnabled('asm_debugger:lcd16x2')) (1, 'LCD 16×2'),
      if (flags.isEnabled('asm_debugger:sevenSegMux')) (2, '7-Seg'),
      if (flags.isEnabled('asm_debugger:keypad4x4')) (3, 'Keypad'),
      if (flags.isEnabled('asm_debugger:motorBuzzer')) (4, 'Motor'),
      if (flags.isEnabled('asm_debugger:uartTerminal')) (5, 'UART'),
    ];
    final active =
        tabs.any((t) => t.$1 == _benchTab) ? _benchTab : tabs.first.$1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UnderlineTabStrip<int>(
          options: tabs.map((t) => t.$1).toList(),
          selected: active,
          labelBuilder: (id) => tabs.firstWhere((t) => t.$1 == id).$2,
          onSelected: (id) => setState(() => _benchTab = id),
        ),
        const SizedBox(height: 12),
        if (active == 0) _buildLedsAndSwitches(),
        if (active == 1) _buildLcd16x2(),
        if (active == 2) _buildSevenSeg(),
        if (active == 3) _buildKeypad4x4(),
        if (active == 4) _buildStepperMotor(),
        if (active == 5) _buildUartTerminal(),
      ],
    );
  }

  Widget _buildLedsAndSwitches() {
    final brand = context.brand;
    final vm = widget.ctrl.vm;
    final port = widget.state.selectedLedPort;
    final portByte = vm.getPort(port);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('PORT P$port OUTPUT LEDs',
                  style: AppTypography.label.copyWith(color: brand.textMuted)),
            ),
            DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: port,
                isDense: true,
                style: AppTypography.mono.copyWith(
                  fontSize: 12,
                  color: brand.primary,
                  fontWeight: FontWeight.w700,
                ),
                items: List.generate(
                  4,
                  (p) => DropdownMenuItem(value: p, child: Text('PORT P$p')),
                ),
                onChanged: (p) {
                  if (p != null) widget.ctrl.setLedPort(p);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.scopeBg,
            borderRadius: AppRadius.brSm,
            border: Border.all(color: brand.border),
          ),
          child: Row(
            children: List.generate(8, (i) {
              final bit = 7 - i;
              final pinLevel = (portByte >> bit) & 1;
              final floating = port == 0 && !vm.port0HasPullUp && pinLevel == 1;
              final lit = floating
                  ? false
                  : (vm.ledActiveLow ? pinLevel == 0 : pinLevel == 1);
              final baseColor = floating
                  ? const Color(0xFFF59E0B)
                  : (vm.ledActiveLow
                      ? const Color(0xFF22C55E)
                      : const Color(0xFFFBBF24));
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: lit
                            ? RadialGradient(
                                colors: [
                                  Colors.white,
                                  baseColor,
                                  baseColor.withValues(alpha: 0.7),
                                ],
                                stops: const [0.0, 0.45, 1.0],
                              )
                            : null,
                        color: lit ? null : const Color(0xFF1E293B),
                        border: Border.all(
                          color: lit ? baseColor : const Color(0xFF334155),
                          width: 1.3,
                        ),
                        boxShadow: lit
                            ? [
                                BoxShadow(
                                  color: baseColor.withValues(alpha: 0.55),
                                  blurRadius: 8,
                                ),
                              ]
                            : null,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('P$port.$bit',
                        style: AppTypography.mono.copyWith(
                            fontSize: 9.5, color: const Color(0xFF94A3B8))),
                    Text(
                      floating ? 'Z' : '$pinLevel',
                      style: AppTypography.mono.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: floating
                            ? const Color(0xFFF59E0B)
                            : (lit ? baseColor : const Color(0xFF64748B)),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 10),
        Text('PUSH BUTTONS / DIP SWITCHES (TAP TO PULL LOW)',
            style: AppTypography.label.copyWith(
              fontSize: 10,
              letterSpacing: 0.7,
              color: brand.textMuted,
            )),
        const SizedBox(height: 6),
        Row(
          children: List.generate(8, (i) {
            final bit = 7 - i;
            final pulledLow = ((vm.portInputMasks[port] >> bit) & 1) == 0;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == 7 ? 0 : 4),
                child: InkWell(
                  borderRadius: AppRadius.brSm,
                  onTap: () => widget.ctrl.toggleInputBit(port, bit),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 42),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: pulledLow
                          ? brand.secondary.withValues(alpha: 0.2)
                          : brand.surfaceCard,
                      borderRadius: AppRadius.brSm,
                      border: Border.all(
                        color: pulledLow ? brand.secondary : brand.border,
                      ),
                    ),
                    child: Text(
                      'S$bit\n${pulledLow ? "0" : "1"}',
                      textAlign: TextAlign.center,
                      style: AppTypography.mono.copyWith(
                        fontSize: 10,
                        color: pulledLow ? brand.secondary : brand.textMuted,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: SwitchListTile.adaptive(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('Active-LOW Sink',
                    style: TextStyle(fontSize: 12.5)),
                value: vm.ledActiveLow,
                onChanged: widget.ctrl.setLedActiveLow,
              ),
            ),
            Expanded(
              child: SwitchListTile.adaptive(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: const Text('P0 Pull-Up', style: TextStyle(fontSize: 12.5)),
                value: vm.port0HasPullUp,
                onChanged: widget.ctrl.setPort0PullUp,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLcd16x2() {
    final lcd = widget.ctrl.vm.lcd;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Classic backlit green-teal HD44780 dot-matrix bezel
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFF0E2922),
            borderRadius: AppRadius.brSm,
            border: Border.all(color: const Color(0xFF2DD4BF), width: 1.5),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lcd.displayOn ? lcd.row1 : '                ',
                  style: AppTypography.mono.copyWith(
                    fontSize: 18,
                    letterSpacing: 2.2,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF5EEAD4),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  lcd.displayOn ? lcd.row2 : '                ',
                  style: AppTypography.mono.copyWith(
                    fontSize: 18,
                    letterSpacing: 2.2,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF5EEAD4),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Bus: D0–D7 = P1 · RS=P3.5 · RW=P3.6 · EN=P3.7 (${lcd.fourBitMode ? "4-bit" : "8-bit"})',
          style: AppTypography.mono.copyWith(
            fontSize: 11,
            color: context.brand.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            FilledButton.tonal(
              onPressed: widget.ctrl.loadLcdDemoText,
              child: const Text('Demo Text'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: widget.ctrl.clearLcd,
              child: const Text('Clear LCD'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSevenSeg() {
    final vm = widget.ctrl.vm;
    final portByte = vm.getPort(widget.state.selectedLedPort);
    final mask = SevenSegDecoder.activeMask(
      portByte,
      commonAnode: widget.state.commonAnode7Seg,
    );
    final glyph = SevenSegDecoder.decodeGlyph(
      portByte,
      commonAnode: widget.state.commonAnode7Seg,
    );
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.scopeBg,
            borderRadius: AppRadius.brSm,
            border: Border.all(color: context.brand.border),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 72,
                height: 110,
                child: CustomPaint(painter: _SevenSegPainter(mask: mask)),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'P${widget.state.selectedLedPort} = 0x${_h2(portByte)}',
                      style: AppTypography.mono.copyWith(
                        fontSize: 16,
                        color: const Color(0xFF2DD4BF),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Decoded glyph: "$glyph"',
                      style: AppTypography.bodySm
                          .copyWith(color: const Color(0xFF94A3B8)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.state.commonAnode7Seg
                          ? 'Common Anode (0 = ON)'
                          : 'Common Cathode (1 = ON)',
                      style: AppTypography.mono.copyWith(
                        fontSize: 11,
                        color: const Color(0xFFF59E0B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SwitchListTile.adaptive(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: const Text('Common Anode wiring'),
          value: widget.state.commonAnode7Seg,
          onChanged: widget.ctrl.toggleCommonAnode,
        ),
      ],
    );
  }

  Widget _buildKeypad4x4() {
    final vm = widget.ctrl.vm;
    final pressed = vm.pressedKeypadKey;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Rows: P2.0–P2.3 · Cols: P2.4–P2.7 (P2 readback = 0x${_h2(vm.getPort(2))})',
          style: AppTypography.mono.copyWith(
            fontSize: 11.5,
            color: context.brand.textMuted,
          ),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 16,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 1.8,
          ),
          itemBuilder: (context, idx) {
            final r = idx ~/ 4;
            final c = idx % 4;
            final lbl = Keypad4x4.labels[r][c];
            final active = pressed == (r, c);
            return InkWell(
              borderRadius: AppRadius.brSm,
              onTap: () => widget.ctrl.setKeypadKey(active ? null : (r, c)),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active
                      ? context.brand.primary.withValues(alpha: 0.24)
                      : context.brand.surfaceCard,
                  borderRadius: AppRadius.brSm,
                  border: Border.all(
                    color: active ? context.brand.primary : context.brand.border,
                    width: active ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  lbl,
                  style: AppTypography.mono.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: active ? context.brand.primary : context.brand.text,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildStepperMotor() {
    final s = widget.ctrl.vm.stepper;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.scopeBg,
            borderRadius: AppRadius.brSm,
            border: Border.all(color: context.brand.border),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 84,
                height: 84,
                child: CustomPaint(painter: _StepperRotorPainter(angleDeg: s.angleDeg)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${s.angleDeg.toStringAsFixed(1)}°  (${s.stepCount} steps)',
                      style: AppTypography.mono.copyWith(
                        fontSize: 15,
                        color: const Color(0xFF2DD4BF),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'P2.0–P2.3 Coils: ${s.activeCoils.toRadixString(2).padLeft(4, '0')}B',
                      style: AppTypography.mono.copyWith(
                        fontSize: 12,
                        color: const Color(0xFF94A3B8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (s.faultMessage != null) ...[
          const SizedBox(height: 8),
          AccentCallout(color: AppColors.danger, message: s.faultMessage!),
        ],
      ],
    );
  }

  Widget _buildUartTerminal() {
    final vm = widget.ctrl.vm;
    final txAscii = String.fromCharCodes(
      vm.serialTxLog.map((b) => (b >= 32 && b < 127) ? b : 46),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.scopeBg,
            borderRadius: AppRadius.brSm,
            border: Border.all(color: context.brand.border),
          ),
          child: Text(
            vm.serialTxLog.isEmpty
                ? '(TX buffer empty — MOV SBUF, #41H to transmit)'
                : '$txAscii\n[${vm.serialTxLog.map(_h2).join(' ')}]',
            style: AppTypography.mono.copyWith(
              fontSize: 12,
              color: const Color(0xFF4ADE80),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _uartRxCtrl,
                decoration: const InputDecoration(hintText: 'Inject RX text...'),
                style: AppTypography.mono,
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: () {
                if (_uartRxCtrl.text.isEmpty) return;
                widget.ctrl.sendUartRx(_uartRxCtrl.text);
                _uartRxCtrl.clear();
              },
              child: const Text('Send'),
            ),
          ],
        ),
      ],
    );
  }
}

class _SevenSegPainter extends CustomPainter {
  _SevenSegPainter({required this.mask});
  final int mask;

  @override
  void paint(Canvas canvas, Size size) {
    final onPaint = Paint()..color = const Color(0xFFEF4444);
    final offPaint = Paint()..color = const Color(0xFF1F2937);
    Paint seg(int bit) => ((mask >> bit) & 1) == 1 ? onPaint : offPaint;

    final w = size.width;
    final h = size.height;
    const t = 8.0;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(10, 4, w - 24, t), const Radius.circular(3)), seg(0)); // a
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w - 14, 12, t, h / 2 - 16), const Radius.circular(3)), seg(1)); // b
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w - 14, h / 2 + 4, t, h / 2 - 16), const Radius.circular(3)), seg(2)); // c
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(10, h - 12, w - 24, t), const Radius.circular(3)), seg(3)); // d
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(2, h / 2 + 4, t, h / 2 - 16), const Radius.circular(3)), seg(4)); // e
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(2, 12, t, h / 2 - 16), const Radius.circular(3)), seg(5)); // f
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(10, h / 2 - 4, w - 24, t), const Radius.circular(3)), seg(6)); // g
    canvas.drawCircle(Offset(w - 3, h - 8), 4.5, seg(7)); // dp
  }

  @override
  bool shouldRepaint(covariant _SevenSegPainter old) => old.mask != mask;
}

class _StepperRotorPainter extends CustomPainter {
  _StepperRotorPainter({required this.angleDeg});
  final double angleDeg;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 4;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final rad = (angleDeg - 90) * math.pi / 180;
    final tip = Offset(c.dx + (r - 8) * math.cos(rad), c.dy + (r - 8) * math.sin(rad));
    canvas.drawLine(
      c,
      tip,
      Paint()
        ..color = const Color(0xFF2DD4BF)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(c, 5, Paint()..color = const Color(0xFFF59E0B));
  }

  @override
  bool shouldRepaint(covariant _StepperRotorPainter old) => old.angleDeg != angleDeg;
}
