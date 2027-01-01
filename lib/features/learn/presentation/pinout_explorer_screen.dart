import 'package:flutter/material.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../simulator/domain/models/ic80xx_models.dart';
import '../domain/i8085_learn_data.dart';
import '../domain/i8255_learn_data.dart';
import '../domain/ic80xx_learn_data.dart';

class PinoutExplorerScreen extends StatefulWidget {
  const PinoutExplorerScreen({super.key});

  @override
  State<PinoutExplorerScreen> createState() => _PinoutExplorerScreenState();
}

class _PinoutExplorerScreenState extends State<PinoutExplorerScreen> {
  String _selectedChipId = Mcs51Variant.ic8051.id;
  int _selectedPin = 39;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final flags = FeatureFlagService.instance;
    return ListenableBuilder(
      listenable: flags,
      builder: (context, _) {
        final show8085 = flags.isChipEnabled('8085a');
        final show8255 = flags.isChipEnabled('8255a');
        final chipOptions = <({String id, String label})>[
          for (final v in Mcs51Variant.values) (id: v.id, label: v.label),
          if (show8085) (id: '8085a', label: '8085A (Microprocessor)'),
          if (show8255) (id: '8255a', label: '8255A PPI (Peripheral)'),
        ];
        final activeId = chipOptions.any((c) => c.id == _selectedChipId)
            ? _selectedChipId
            : Mcs51Variant.ic8051.id;
        final pins = switch (activeId) {
          '8085a' => I8085LearnData.dip40Pins,
          '8255a' => I8255LearnData.dip40Pins,
          _ => Ic80xxLearnData.dip40Pins(Mcs51Variant.fromId(activeId)),
        };
        final selected = pins.firstWhere((p) => p.number == _selectedPin);
        final showTips = flags.isEnabled('pinout_explorer:mistakesTip');
        final isCriticalPin = switch (activeId) {
          '8085a' => selected.number == 6 ||
              (selected.number >= 12 && selected.number <= 19) ||
              selected.number == 36,
          '8255a' => selected.number == 7 ||
              selected.number == 26 ||
              selected.number == 27 ||
              selected.number == 35,
          _ => selected.number == 31 ||
              (selected.number >= 32 && selected.number <= 39),
        };

        return Scaffold(
          appBar: AppBar(title: const Text('DIP-40 Pinout')),
          body: Column(
            children: [
              InstrumentSection(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InstrumentDropdown<String>(
                      label: 'IC Variant',
                      value: activeId,
                      items: chipOptions.map((c) => c.id).toList(),
                      labelBuilder: (id) =>
                          chipOptions.firstWhere((c) => c.id == id).label,
                      onChanged: (id) => setState(() => _selectedChipId = id),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: brand.primary.withValues(alpha: brand.isDark ? 0.2 : 0.12),
                            borderRadius: AppRadius.brSm,
                          ),
                          child: Text(
                            'PIN ${selected.number}',
                            style: AppTypography.mono.copyWith(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: brand.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(selected.name, style: AppTypography.titleLg),
                        const Spacer(),
                        Text(
                          selected.electricalType,
                          style: AppTypography.label.copyWith(
                            fontSize: 11,
                            color: brand.textMuted,
                          ),
                        ),
                      ],
                    ),
                    if (selected.altFunction != '—') ...[
                      const SizedBox(height: 4),
                      Text(
                        'ALT: ${selected.altFunction}',
                        style: AppTypography.mono.copyWith(
                          fontSize: 12,
                          color: brand.secondary,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(selected.description, style: AppTypography.bodySm),
                    if (showTips) ...[
                      const SizedBox(height: 8),
                      AccentCallout(
                        color: isCriticalPin ? AppColors.danger : AppColors.warning,
                        message: selected.mistakeTip,
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  children: [
                    // Physical DIP-40 package visualization with center epoxy body,
                    // top orientation notch, Pin-1 dot, and flanking metallic leads.
                    SizedBox(
                      height: 20 * 36.0,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 5,
                            child: Column(
                              children: List.generate(
                                20,
                                (row) => _buildPinRow(pins[row], isLeft: true),
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 92,
                            child: CustomPaint(
                              painter: _DipPackageBodyPainter(
                                chipLabel: activeId.toUpperCase(),
                                isDark: brand.isDark,
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                          Expanded(
                            flex: 5,
                            child: Column(
                              children: List.generate(
                                20,
                                (row) => _buildPinRow(pins[39 - row], isLeft: false),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPinRow(DipPinInfo pin, {required bool isLeft}) {
    final brand = context.brand;
    final selected = pin.number == _selectedPin;
    final leadColor = selected ? brand.primary : (brand.isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8));
    final numStyle = AppTypography.mono.copyWith(
      fontSize: 10.5,
      color: selected ? brand.primary : brand.textMuted,
    );
    final nameStyle = AppTypography.mono.copyWith(
      fontSize: 11.5,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
      color: selected ? brand.primary : brand.text,
    );

    final labelWidgets = isLeft
        ? [
            Expanded(
              child: Text(
                pin.name,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: nameStyle,
              ),
            ),
            const SizedBox(width: 6),
            Text('${pin.number}'.padLeft(2, '0'), style: numStyle),
            const SizedBox(width: 5),
            Container(width: 10, height: 5, color: leadColor),
          ]
        : [
            Container(width: 10, height: 5, color: leadColor),
            const SizedBox(width: 5),
            Text('${pin.number}'.padLeft(2, '0'), style: numStyle),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                pin.name,
                textAlign: TextAlign.left,
                overflow: TextOverflow.ellipsis,
                style: nameStyle,
              ),
            ),
          ];

    return InkWell(
      onTap: () => setState(() => _selectedPin = pin.number),
      child: Container(
        height: 36,
        padding: EdgeInsets.only(left: isLeft ? 4 : 0, right: isLeft ? 0 : 4),
        decoration: BoxDecoration(
          color: selected
              ? brand.primary.withValues(alpha: brand.isDark ? 0.14 : 0.09)
              : Colors.transparent,
          borderRadius: isLeft
              ? const BorderRadius.horizontal(left: Radius.circular(4))
              : const BorderRadius.horizontal(right: Radius.circular(4)),
        ),
        child: Row(children: labelWidgets),
      ),
    );
  }
}

class _DipPackageBodyPainter extends CustomPainter {
  _DipPackageBodyPainter({required this.chipLabel, required this.isDark});

  final String chipLabel;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(6),
    );
    final bodyPaint = Paint()
      ..color = isDark ? const Color(0xFF1A1F26) : const Color(0xFF262D36);
    final borderPaint = Paint()
      ..color = isDark ? const Color(0xFF334155) : const Color(0xFF475569)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    canvas.drawRRect(rect, bodyPaint);
    canvas.drawRRect(rect, borderPaint);

    // Top U-shaped IC orientation notch
    canvas.drawArc(
      Rect.fromCenter(center: Offset(size.width / 2, 0), width: 28, height: 22),
      0,
      3.14159,
      true,
      Paint()..color = isDark ? const Color(0xFF0A0E13) : const Color(0xFFF7F8FA),
    );

    // Pin-1 circular dimple indicator
    canvas.drawCircle(
      const Offset(16, 20),
      4.5,
      Paint()..color = const Color(0xFF2DD4BF).withValues(alpha: 0.75),
    );

    // Vertical silkscreen chip marking
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-1.5708);
    final tp = TextPainter(
      text: TextSpan(
        text: '$chipLabel   DIP-40',
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 3.0,
          color: Color(0xFF94A3B8),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DipPackageBodyPainter oldDelegate) =>
      oldDelegate.chipLabel != chipLabel || oldDelegate.isDark != isDark;
}
