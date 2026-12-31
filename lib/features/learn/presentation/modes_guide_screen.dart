import 'package:flutter/material.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/ic80xx_learn_data.dart';

class ModesGuideScreen extends StatelessWidget {
  const ModesGuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Operating Modes & Memory Map')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: [
          const SectionHeader(title: 'Core Architecture Rules'),
          ...Ic80xxLearnData.operatingModesNotes.map(
            (note) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LabCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle_outline,
                        color: AppColors.primary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(note, style: AppTypography.bodyMd)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const SectionHeader(title: 'Internal RAM Map (8051 / 8052)'),
          const LabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('00H – 1FH : 4 Register Banks (R0–R7, selected by RS1:RS0)',
                    style: AppTypography.mono),
                SizedBox(height: 4),
                Text('20H – 2FH : Bit-Addressable RAM (128 bits = 00H–7FH)',
                    style: AppTypography.mono),
                SizedBox(height: 4),
                Text('30H – 7FH : Scratchpad RAM & Stack (safe SP init >= 30H)',
                    style: AppTypography.mono),
                SizedBox(height: 4),
                Text('80H – FFH : SFRs (Direct) | Upper 128B RAM on 8052 (Indirect)',
                    style: AppTypography.mono),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
