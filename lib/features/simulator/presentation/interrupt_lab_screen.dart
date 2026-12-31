import 'package:flutter/material.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/engine/mcs51_interrupt_engine.dart';

class InterruptLabScreen extends StatefulWidget {
  const InterruptLabScreen({super.key});

  @override
  State<InterruptLabScreen> createState() => _InterruptLabScreenState();
}

class _InterruptLabScreenState extends State<InterruptLabScreen> {
  InterruptState _s = const InterruptState(
    ie: 0x8F, // EA=1, INT0/TF0/INT1/TF1 enabled
    ip: 0x01, // INT0 high priority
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
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: [
          LabCard(
            tintColor: _s.activeStack.isNotEmpty ? AppColors.secondary : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_s.lastEvent,
                    style: AppTypography.mono.copyWith(color: brand.primary)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    SignalBadge(
                      label: _s.activeStack.isEmpty
                          ? 'MAIN LOOP'
                          : 'ISR STACK: ${_s.activeStack.join(' → ')}',
                      color: _s.activeStack.isEmpty
                          ? AppColors.info
                          : AppColors.secondary,
                    ),
                    SignalBadge(
                      label: _s.globalEnabled ? 'EA = 1' : 'EA = 0 (MASKED)',
                      color: _s.globalEnabled
                          ? AppColors.success
                          : AppColors.danger,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_s.retWarning) ...[
            const SizedBox(height: 8),
            const WarningBanner(
              isFault: true,
              message:
                  'RET does NOT clear the 8051 interrupt priority flip-flop! Always end ISRs with RETI.',
            ),
          ],
          const SizedBox(height: 10),
          LabCard(
            child: RegisterBitStrip(
              title: 'IE Register (0xA8)',
              value: _s.ie,
              bitLabels: const ['EA', '—', 'ET2', 'ES', 'ET1', 'EX1', 'ET0', 'EX0'],
              onBitToggle: (bit) =>
                  setState(() => _s = Mcs51InterruptEngine.toggleIeBit(_s, bit)),
            ),
          ),
          const SizedBox(height: 10),
          LabCard(
            child: RegisterBitStrip(
              title: 'IP Register (0xB8) — High Priority',
              value: _s.ip,
              bitLabels: const ['—', '—', 'PT2', 'PS', 'PT1', 'PX1', 'PT0', 'PX0'],
              onBitToggle: (bit) =>
                  setState(() => _s = Mcs51InterruptEngine.toggleIpBit(_s, bit)),
            ),
          ),
          const SizedBox(height: 10),
          LabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Inject Hardware Interrupts',
                    style: AppTypography.titleMd),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: Mcs51InterruptEngine.sources
                      .map(
                        (src) => FilledButton.tonal(
                          onPressed: () => setState(() =>
                              _s = Mcs51InterruptEngine.trigger(_s, src.id)),
                          child: Text('${src.id} (${src.vectorHex})'),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton(
                      onPressed: () => setState(
                          () => _s = Mcs51InterruptEngine.returnFromIsr(_s)),
                      child: const Text('Execute RETI'),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(() => _s =
                          Mcs51InterruptEngine.returnFromIsr(_s,
                              usedRetInsteadOfReti: true)),
                      child: const Text('Test Wrong RET'),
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
