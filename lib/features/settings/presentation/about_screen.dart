import 'package:flutter/material.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/primitives.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About & Disclaimer')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: const [
          LabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('IC80XX Lab', style: AppTypography.titleLg),
                SizedBox(height: 4),
                Text('Version 2.0.0+10001', style: AppTypography.mono),
                Text('Package: com.nortons.a8051microcontroller',
                    style: AppTypography.mono),
                SizedBox(height: 10),
                Text(
                  'Offline-first educational simulator for the MCS-51 (8051, 8052, AT89S51, 8031) microcontroller family with config-gated roadmap for 8085A, 8086, 8255A, and 8253 ICs.',
                  style: AppTypography.bodyMd,
                ),
              ],
            ),
          ),
          SizedBox(height: 10),
          WarningBanner(
            message:
                'Safety & Accuracy Disclaimer: Simulations model ideal and approximate IC timing/electrical behavior for learning. Always verify voltage levels, sink/source current limits, tolerances, and timing against official manufacturer datasheets before assembling real hardware.',
          ),
        ],
      ),
    );
  }
}
