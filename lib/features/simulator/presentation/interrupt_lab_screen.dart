import 'package:flutter/material.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/engine/mcs51_interrupt_engine.dart';

class InterruptLabScreen extends StatefulWidget {
  const InterruptLabScreen({super.key});

  @override
  State<InterruptLabScreen> createState() => _InterruptLabScreenState();
}

class _InterruptLabScreenState extends State<InterruptLabScreen> {
  InterruptState _s = const InterruptState(
    ie: 0x8F,
    ip: 0x01,
    pendingMask: 0,
    activeStack: [],
    lastEvent: 'Ready — toggle IE/IP bits and fire interrupt events.',
    retWarning: false,
  );

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Scaffold(
      appBar: AppBar(title: const Text('Interrupt Priority Lab')),
      body: ListView(
        children: [
          InstrumentSection(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InlineSpecStrip(
                  items: [
                    (
                      label: 'Global EA',
                      value: _s.globalEnabled ? 'ENABLED' : 'MASKED',
                      accent: _s.globalEnabled ? AppColors.success : AppColors.danger,
                    ),
                    (
                      label: 'ISR Stack',
                      value: _s.activeStack.isEmpty ? 'MAIN' : _s.activeStack.join(' → '),
                      accent: _s.activeStack.isEmpty ? brand.text : AppColors.secondary,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _s.lastEvent,
                  style: AppTypography.mono.copyWith(fontSize: 12, color: brand.primary),
                ),
                if (_s.retWarning) ...[
                  const SizedBox(height: 10),
                  const AccentCallout(
                    color: AppColors.danger,
                    message: 'RET does NOT clear the priority flip-flop! Always end ISRs with RETI.',
                  ),
                ],
              ],
            ),
          ),
          InstrumentSection(
            title: 'Enable & Priority Registers',
            child: Column(
              children: [
                RegisterBitStrip(
                  title: 'IE (0xA8)',
                  value: _s.ie,
                  bitLabels: const ['EA', '—', 'ET2', 'ES', 'ET1', 'EX1', 'ET0', 'EX0'],
                  onBitToggle: (bit) => setState(() => _s = Mcs51InterruptEngine.toggleIeBit(_s, bit)),
                ),
                const SizedBox(height: 14),
                RegisterBitStrip(
                  title: 'IP (0xB8) — High Priority',
                  value: _s.ip,
                  bitLabels: const ['—', '—', 'PT2', 'PS', 'PT1', 'PX1', 'PT0', 'PX0'],
                  onBitToggle: (bit) => setState(() => _s = Mcs51InterruptEngine.toggleIpBit(_s, bit)),
                ),
              ],
            ),
          ),
          InstrumentSection(
            title: 'Inject Vector Pulse',
            showBottomDivider: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...Mcs51InterruptEngine.sources.map(
                  (src) => Container(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: brand.border.withValues(alpha: 0.5)),
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 60,
                          child: Text(src.vectorHex, style: AppTypography.mono.copyWith(color: brand.primary)),
                        ),
                        Expanded(child: Text(src.name, style: AppTypography.bodySm)),
                        FilledButton.tonal(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(70, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: () => setState(() => _s = Mcs51InterruptEngine.trigger(_s, src.id)),
                          child: Text(src.id, style: const TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () => setState(() => _s = Mcs51InterruptEngine.returnFromIsr(_s)),
                        child: const Text('Execute RETI'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(
                          () => _s = Mcs51InterruptEngine.returnFromIsr(_s, usedRetInsteadOfReti: true),
                        ),
                        child: const Text('Test Wrong RET'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
