import 'package:flutter/material.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/engine/mcs51_bus_timing_engine.dart';

class BusTimingScreen extends StatefulWidget {
  const BusTimingScreen({super.key});

  @override
  State<BusTimingScreen> createState() => _BusTimingScreenState();
}

class _BusTimingScreenState extends State<BusTimingScreen> {
  BusCycleMode _mode = BusCycleMode.externalRom;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final showMovx =
        FeatureFlagService.instance.isEnabled('bus_timing:movxDemo');
    final modes = BusCycleMode.values
        .where((m) => showMovx || (m != BusCycleMode.movxRead && m != BusCycleMode.movxWrite))
        .toList();
    final samples = Mcs51BusTimingEngine.generate(_mode);

    return Scaffold(
      appBar: AppBar(title: const Text('Bus Timing Logic Analyzer')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: [
          OptionChipGroup<BusCycleMode>(
            options: modes,
            selected: _mode,
            labelBuilder: (m) => m.label,
            onSelected: (m) => setState(() => _mode = m),
          ),
          const SizedBox(height: 10),
          LabCard(
            tintColor: brand.primary,
            child: Text(_mode.summary, style: AppTypography.bodyMd),
          ),
          const SizedBox(height: 10),
          LabCard(
            padding: const EdgeInsets.all(10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: 620,
                height: samples.length * 46.0 + 28,
                child: CustomPaint(
                  painter: _LogicAnalyzerPainter(
                    samples: samples,
                    textColor: brand.text,
                    mutedColor: brand.textMuted,
                    gridColor: brand.border,
                    highColor: brand.signalHigh,
                    activeLowColor: brand.signalFault,
                    busColor: AppColors.adaptForDark(
                      AppColors.secondary,
                      isDark: brand.isDark,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tip: Scroll horizontally to inspect all 12 T-states (S1P1–S6P2) of one machine cycle.',
            style: AppTypography.bodySm.copyWith(color: brand.textMuted),
          ),
        ],
      ),
    );
  }
}

class _LogicAnalyzerPainter extends CustomPainter {
  _LogicAnalyzerPainter({
    required this.samples,
    required this.textColor,
    required this.mutedColor,
    required this.gridColor,
    required this.highColor,
    required this.activeLowColor,
    required this.busColor,
  });

  final List<BusChannelSample> samples;
  final Color textColor;
  final Color mutedColor;
  final Color gridColor;
  final Color highColor;
  final Color activeLowColor;
  final Color busColor;

  @override
  void paint(Canvas canvas, Size size) {
    const labelWidth = 64.0;
    const rowHeight = 46.0;
    const topPad = 24.0;
    final stepW = (size.width - labelWidth) / 12.0;

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 1;

    // T-state header & vertical gridlines
    for (var t = 0; t <= 12; t++) {
      final x = labelWidth + t * stepW;
      canvas.drawLine(Offset(x, topPad), Offset(x, size.height), gridPaint);
      if (t < 12) {
        final tp = TextPainter(
          text: TextSpan(
            text: 'T${t + 1}',
            style: TextStyle(fontSize: 10, color: mutedColor),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(x + (stepW - tp.width) / 2, 4));
      }
    }

    for (var r = 0; r < samples.length; r++) {
      final ch = samples[r];
      final rowTop = topPad + r * rowHeight;
      final midY = rowTop + rowHeight / 2;
      final hiY = rowTop + 10;
      final loY = rowTop + rowHeight - 10;

      final namePainter = TextPainter(
        text: TextSpan(
          text: ch.name,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: ch.isActiveLow ? activeLowColor : textColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      namePainter.paint(canvas, Offset(2, midY - namePainter.height / 2));

      if (ch.busLabels != null) {
        final p = Paint()
          ..color = busColor
          ..strokeWidth = 1.6
          ..style = PaintingStyle.stroke;
        for (var i = 0; i < ch.busLabels!.length; i++) {
          final x0 = labelWidth + i * stepW;
          final x1 = x0 + stepW;
          final rect = Rect.fromLTRB(x0 + 1, hiY, x1 - 1, loY);
          canvas.drawRect(rect, p);
          final lp = TextPainter(
            text: TextSpan(
              text: ch.busLabels![i],
              style: TextStyle(fontSize: 8.5, color: textColor),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          lp.paint(
            canvas,
            Offset(x0 + (stepW - lp.width) / 2, midY - lp.height / 2),
          );
        }
      } else {
        final tracePaint = Paint()
          ..color = ch.isActiveLow ? activeLowColor : highColor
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
      oldDelegate.samples != samples || oldDelegate.textColor != textColor;
}
