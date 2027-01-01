import 'package:flutter/material.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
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
    final matrix = Mcs51UartEngine.compareCrystals(targetBaud: _baud, smod: _smod);
    final showMatrix = FeatureFlagService.instance.isEnabled('uart_lab:baudErrorMatrix');

    return Scaffold(
      appBar: AppBar(title: const Text('UART & Baud Lab')),
      body: ListView(
        children: [
          InstrumentSection(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: InstrumentDropdown<double>(
                        label: 'Crystal (XTAL)',
                        value: _crystalHz,
                        items: Mcs51UartEngine.commonCrystalsHz,
                        labelBuilder: CrystalFrequencyPicker.formatMhz,
                        onChanged: (hz) => setState(() => _crystalHz = hz),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InstrumentDropdown<int>(
                        label: 'Target Baud',
                        value: _baud,
                        items: Mcs51UartEngine.standardBauds,
                        labelBuilder: (b) => '$b bps',
                        onChanged: (b) => setState(() => _baud = b),
                      ),
                    ),
                  ],
                ),
                SwitchListTile.adaptive(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('PCON.SMOD = 1 (Double baud rate)',
                      style: TextStyle(fontSize: 13)),
                  value: _smod,
                  onChanged: (v) => setState(() => _smod = v),
                ),
                const SizedBox(height: 6),
                InlineSpecStrip(
                  items: [
                    (
                      label: 'TH1',
                      value: '0x${res.th1Reload.toRadixString(16).toUpperCase().padLeft(2, '0')}',
                      accent: brand.primary,
                    ),
                    (
                      label: 'Actual',
                      value: res.actualBaud.toStringAsFixed(0),
                      accent: null,
                    ),
                    (
                      label: 'Error',
                      value: '${res.errorPercent.toStringAsFixed(2)}%',
                      accent: res.isFramingSafe ? AppColors.success : AppColors.danger,
                    ),
                  ],
                ),
                if (!res.isFramingSafe) ...[
                  const SizedBox(height: 12),
                  const AccentCallout(
                    color: AppColors.danger,
                    message:
                        'Framing error risk (|err| > 2%). Switch to 11.0592 MHz or enable SMOD=1.',
                  ),
                ],
              ],
            ),
          ),
          InstrumentSection(
            title: "8N1 TX Waveform · '${String.fromCharCode(_txByte)}' (0x${_txByte.toRadixString(16).toUpperCase().padLeft(2, '0')})",
            trailing: Text(
              '${res.bitTimeUs.toStringAsFixed(1)} µs/bit',
              style: AppTypography.mono.copyWith(fontSize: 11, color: brand.signalInfo),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 108,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: AppColors.scopeBg,
                    borderRadius: AppRadius.brSm,
                    border: Border.all(color: brand.border),
                  ),
                  child: CustomPaint(painter: _UartWavePainter(bits: frame)),
                ),
                const SizedBox(height: 10),
                OptionChipGroup<int>(
                  scrollable: true,
                  options: const [0x41, 0x4F, 0x4B, 0x55],
                  selected: _txByte,
                  labelBuilder: (v) =>
                      "'${String.fromCharCode(v)}' 0x${v.toRadixString(16).toUpperCase()}",
                  onSelected: (v) => setState(() => _txByte = v),
                ),
              ],
            ),
          ),
          if (showMatrix)
            InstrumentSection(
              title: 'Crystal Error Comparison @ $_baud bps',
              showBottomDivider: false,
              child: Column(
                children: matrix.map((r) {
                  final errColor = AppColors.adaptForDark(
                    r.isFramingSafe ? AppColors.success : AppColors.danger,
                    isDark: brand.isDark,
                  );
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: brand.border.withValues(alpha: 0.55)),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            CrystalFrequencyPicker.formatMhz(r.crystalHz),
                            style: AppTypography.mono.copyWith(fontSize: 12.5),
                          ),
                        ),
                        SizedBox(
                          width: 84,
                          child: Text(
                            'TH1=0x${r.th1Reload.toRadixString(16).toUpperCase().padLeft(2, '0')}',
                            style: AppTypography.mono.copyWith(
                              fontSize: 12,
                              color: brand.textMuted,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 68,
                          child: Text(
                            '${r.errorPercent.toStringAsFixed(2)}%',
                            textAlign: TextAlign.right,
                            style: AppTypography.mono.copyWith(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: errColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _UartWavePainter extends CustomPainter {
  _UartWavePainter({required this.bits});
  final List<UartFrameBit> bits;

  @override
  void paint(Canvas canvas, Size size) {
    const padX = 12.0;
    const topY = 26.0;
    const botY = 72.0;
    final stepW = (size.width - padX * 2) / bits.length;

    final gridPaint = Paint()
      ..color = AppColors.scopeGrid
      ..strokeWidth = 1;
    final tracePaint = Paint()
      ..color = const Color(0xFF2DD4BF)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke;

    final path = Path();
    for (var i = 0; i < bits.length; i++) {
      final x0 = padX + i * stepW;
      final x1 = x0 + stepW;
      canvas.drawLine(Offset(x0, 14), Offset(x0, botY + 8), gridPaint);
      final y = bits[i].level == 1 ? topY : botY;
      if (i == 0) {
        path.moveTo(x0, y);
      } else {
        final prevY = bits[i - 1].level == 1 ? topY : botY;
        if (prevY != y) path.lineTo(x0, y);
      }
      path.lineTo(x1, y);

      final lp = TextPainter(
        text: TextSpan(
          text: bits[i].label,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 8.5,
            color: bits[i].label == 'START' || bits[i].label == 'STOP'
                ? const Color(0xFFF59E0B)
                : const Color(0xFF94A3B8),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      lp.paint(canvas, Offset(x0 + (stepW - lp.width) / 2, botY + 12));
    }
    canvas.drawLine(
      Offset(padX + bits.length * stepW, 14),
      Offset(padX + bits.length * stepW, botY + 8),
      gridPaint,
    );
    canvas.drawPath(path, tracePaint);
  }

  @override
  bool shouldRepaint(covariant _UartWavePainter oldDelegate) =>
      oldDelegate.bits != bits;
}
