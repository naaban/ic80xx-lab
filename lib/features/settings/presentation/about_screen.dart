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
                Text('80xx IC Lab', style: AppTypography.titleLg),
                SizedBox(height: 4),
                Text('Version 2.0.1+30002', style: AppTypography.mono),
                Text('Package: com.nortons.a8051microcontroller',
                    style: AppTypography.mono),
                SizedBox(height: 10),
                Text(
                  'Offline-first 8051 / MCS-51 microcontroller studio and electronics lab supporting 8051, 8052, AT89S51, and 8031 — with assembly debugging, Intel HEX tools, timers, UART, interrupts, bus timing analysis, and interactive virtual peripherals.',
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
