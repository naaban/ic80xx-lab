import 'package:flutter/material.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../domain/engine/mcs51_bus_timing_engine.dart';

class BusTimingScreen extends StatefulWidget {
  const BusTimingScreen({super.key});

  @override
  State<BusTimingScreen> createState() => _BusTimingScreenState();
}

class _BusTimingScreenState extends State<BusTimingScreen> {
  BusCycleMode _mode = BusCycleMode.externalRom;
  int _cursorT = 3; // 0-indexed (T4 default — shows PSEN#/RD#/WR# active phase)

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final showMovx = FeatureFlagService.instance.isEnabled('bus_timing:movxDemo');
    final modes = BusCycleMode.values
        .where((m) => showMovx || (m != BusCycleMode.movxRead && m != BusCycleMode.movxWrite))
        .toList();
    final samples = Mcs51BusTimingEngine.generate(_mode);

    return Scaffold(
      appBar: AppBar(title: const Text('Bus Timing Analyzer')),
      body: ListView(
        children: [
          InstrumentSection(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InstrumentDropdown<BusCycleMode>(
                  label: 'Machine Cycle Mode',
                  value: _mode,
                  items: modes,
                  labelBuilder: (m) => m.label,
                  onChanged: (m) => setState(() => _mode = m),
                ),
                const SizedBox(height: 10),
                Text(
                  _mode.summary,
                  style: AppTypography.bodySm.copyWith(color: brand.textMuted),
                ),
              ],
            ),
          ),
          // OLED Logic Analyzer Bezel with hexagonal diamond bus polygons & cursor
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.scopeBg,
                borderRadius: AppRadius.brSm,
                border: Border.all(color: brand.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: AppColors.scopeGrid)),
                    ),
                    child: Row(
                      children: [
                        Text(
                          'CURSOR: T${_cursorT + 1} (S${(_cursorT ~/ 2) + 1}P${(_cursorT % 2) + 1})',
                          style: AppTypography.mono.copyWith(
                            fontSize: 11.5,
                            color: const Color(0xFF2DD4BF),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'ALE=${samples[1].levels[_cursorT]}  PSEN#=${samples[2].levels[_cursorT]}',
                          style: AppTypography.mono.copyWith(
                            fontSize: 11,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: GestureDetector(
                      onTapDown: (details) {
                        const labelWidth = 66.0;
                        const totalW = 640.0;
                        const stepW = (totalW - labelWidth) / 12.0;
                        final idx = ((details.localPosition.dx - labelWidth) / stepW)
                            .floor()
                            .clamp(0, 11);
                        setState(() => _cursorT = idx);
                      },
                      child: SizedBox(
                        width: 640,
                        height: samples.length * 46.0 + 28,
                        child: CustomPaint(
                          painter: _LogicAnalyzerPainter(
                            samples: samples,
                            cursorT: _cursorT,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'Tap any T-state column to move the measurement cursor; scroll horizontally for all 12 T-states.',
              style: AppTypography.bodySm.copyWith(
                fontSize: 11.5,
                color: brand.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogicAnalyzerPainter extends CustomPainter {
  _LogicAnalyzerPainter({required this.samples, required this.cursorT});

  final List<BusChannelSample> samples;
  final int cursorT;

  @override
  void paint(Canvas canvas, Size size) {
    const labelWidth = 66.0;
    const rowHeight = 46.0;
    const topPad = 24.0;
    final stepW = (size.width - labelWidth) / 12.0;

    // Active cursor column highlight
    final cursorX = labelWidth + cursorT * stepW;
    canvas.drawRect(
      Rect.fromLTWH(cursorX, topPad, stepW, size.height - topPad),
      Paint()..color = const Color(0xFF2DD4BF).withValues(alpha: 0.10),
    );

    final gridPaint = Paint()
      ..color = AppColors.scopeGrid
      ..strokeWidth = 1;

    for (var t = 0; t <= 12; t++) {
      final x = labelWidth + t * stepW;
      canvas.drawLine(Offset(x, topPad), Offset(x, size.height), gridPaint);
      if (t < 12) {
        final isCur = t == cursorT;
        final tp = TextPainter(
          text: TextSpan(
            text: 'T${t + 1}',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 10,
              fontWeight: isCur ? FontWeight.w700 : FontWeight.w500,
              color: isCur ? const Color(0xFF2DD4BF) : const Color(0xFF64748B),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x + (stepW - tp.width) / 2, 5));
      }
    }

    for (var r = 0; r < samples.length; r++) {
      final ch = samples[r];
      final rowTop = topPad + r * rowHeight;
      final midY = rowTop + rowHeight / 2;
      final hiY = rowTop + 10;
      final loY = rowTop + rowHeight - 10;

      // Subtle row separator
      canvas.drawLine(
        Offset(0, rowTop + rowHeight),
        Offset(size.width, rowTop + rowHeight),
        Paint()..color = AppColors.scopeGrid.withValues(alpha: 0.55),
      );

      final namePainter = TextPainter(
        text: TextSpan(
          text: ch.name,
          style: TextStyle(
            fontFamily: 'monospace',
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: ch.isActiveLow ? const Color(0xFFF87171) : const Color(0xFFE2E8F0),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      namePainter.paint(canvas, Offset(8, midY - namePainter.height / 2));

      if (ch.busLabels != null) {
        // Merge contiguous identical bus values into beveled hexagonal diamond polygons!
        final busPaint = Paint()
          ..color = const Color(0xFFF59E0B)
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke;
        final fillPaint = Paint()
          ..color = const Color(0xFFF59E0B).withValues(alpha: 0.08);
        var i = 0;
        while (i < ch.busLabels!.length) {
          final lbl = ch.busLabels![i];
          var j = i + 1;
          while (j < ch.busLabels!.length && ch.busLabels![j] == lbl) {
            j++;
          }
          final x0 = labelWidth + i * stepW;
          final x1 = labelWidth + j * stepW;
          const bevel = 6.0;
          final poly = Path()
            ..moveTo(x0, midY)
            ..lineTo(x0 + bevel, hiY)
            ..lineTo(x1 - bevel, hiY)
            ..lineTo(x1, midY)
            ..lineTo(x1 - bevel, loY)
            ..lineTo(x0 + bevel, loY)
            ..close();
          canvas.drawPath(poly, fillPaint);
          canvas.drawPath(poly, busPaint);

          final lp = TextPainter(
            text: TextSpan(
              text: lbl,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: lbl == 'HI-Z' ? const Color(0xFF64748B) : const Color(0xFFFDE68A),
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          lp.paint(canvas, Offset(x0 + (x1 - x0 - lp.width) / 2, midY - lp.height / 2));
          i = j;
        }
      } else {
        final tracePaint = Paint()
          ..color = ch.isActiveLow ? const Color(0xFFF87171) : const Color(0xFF4ADE80)
          ..strokeWidth = 2.2
          ..style = PaintingStyle.stroke;
        final path = Path();
        for (var i = 0; i < ch.levels.length; i++) {
          final x0 = labelWidth + i * stepW;
          final x1 = x0 + stepW;
          final y = ch.levels[i] == 1 ? hiY : loY;
          if (i == 0) {
            path.moveTo(x0, y);
          } else {
            final prevY = ch.levels[i - 1] == 1 ? hiY : loY;
            if (prevY != y) path.lineTo(x0, y);
          }
          path.lineTo(x1, y);
        }
        canvas.drawPath(path, tracePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LogicAnalyzerPainter oldDelegate) =>
      oldDelegate.samples != samples || oldDelegate.cursorT != cursorT;
}
