import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/models/ic80xx_models.dart';
import 'simulator_providers.dart';

class AsmDebuggerScreen extends ConsumerStatefulWidget {
  const AsmDebuggerScreen({super.key});

  @override
  ConsumerState<AsmDebuggerScreen> createState() => _AsmDebuggerScreenState();
}

class _AsmDebuggerScreenState extends ConsumerState<AsmDebuggerScreen> {
  late final TextEditingController _editor;
  String _lastSyncedSource = '';

  @override
  void initState() {
    super.initState();
    final initial = ref.read(asmLabProvider).source;
    _lastSyncedSource = initial;
    _editor = TextEditingController(text: initial);
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  String _h2(int v) => (v & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0');
  String _h4(int v) => (v & 0xFFFF).toRadixString(16).toUpperCase().padLeft(4, '0');

  Future<void> _saveSnapshot() async {
    final ctrl = ref.read(asmLabProvider.notifier);
    final controller = TextEditingController(
      text: ref.read(asmLabProvider).activeScenarioTitle ?? 'My 8051 Experiment',
    );
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Experiment'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Snapshot name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    await ref.read(savedExperimentsProvider.notifier).save(
          SavedExperiment(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            name: name,
            notes: '${ctrl.vm.variant.label} · ${CrystalFrequencyPicker.formatMhz(ctrl.vm.crystalHz)}',
            variantId: ctrl.vm.variant.id,
            crystalHz: ctrl.vm.crystalHz,
            asmSource: _editor.text,
            savedAtIso: DateTime.now().toIso8601String(),
          ),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Saved "$name"')));
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final state = ref.watch(asmLabProvider);
    final ctrl = ref.read(asmLabProvider.notifier);
    final vm = ctrl.vm;
    final flags = FeatureFlagService.instance;

    if (state.source != _lastSyncedSource) {
      _lastSyncedSource = state.source;
      _editor.text = state.source;
    }

    final showBench = flags.isEnabled('asm_debugger:virtualBench');
    final showWarnings = flags.isEnabled('asm_debugger:faultWarnings');
    final portByte = vm.getPort(state.selectedLedPort);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ASM Debugger'),
        actions: [
          IconButton(
            tooltip: 'Save snapshot',
            onPressed: _saveSnapshot,
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
        ],
      ),
      body: ListView(
        children: [
          // Single-row compact IDE debug toolbar (never wraps into 3+1)
          InstrumentSection(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                      shape: const RoundedRectangleBorder(borderRadius: AppRadius.brSm),
                    ),
                    onPressed: () {
                      ctrl.assembleAndLoad(_editor.text);
                      _lastSyncedSource = _editor.text;
                    },
                    child: const Text('Asm', style: TextStyle(fontSize: 12.5)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                      shape: const RoundedRectangleBorder(borderRadius: AppRadius.brSm),
                    ),
                    onPressed: vm.program.isValid ? ctrl.step : null,
                    child: const Text('Step', style: TextStyle(fontSize: 12.5)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                      shape: const RoundedRectangleBorder(borderRadius: AppRadius.brSm),
                    ),
                    onPressed: vm.program.isValid ? () => ctrl.run() : null,
                    child: const Text('Run', style: TextStyle(fontSize: 12.5)),
                  ),
                ),
                const SizedBox(width: 6),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.brSm),
                  ),
                  onPressed: ctrl.reset,
                  child: const Icon(Icons.restart_alt_rounded, size: 18),
                ),
              ],
            ),
          ),
          // Status / warnings
          if (vm.program.errors.isNotEmpty || vm.lastError != null || (showWarnings && vm.warnings.isNotEmpty))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                children: [
                  if (vm.program.errors.isNotEmpty)
                    AccentCallout(
                      color: AppColors.danger,
                      message: vm.program.errors.map((e) => 'L${e.lineNumber}: ${e.message}').join('\n'),
                    ),
                  if (vm.lastError != null)
                    AccentCallout(color: AppColors.danger, message: vm.lastError!),
                  if (showWarnings)
                    ...vm.warnings.map(
                      (w) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: AccentCallout(
                          color: w.isFault ? AppColors.danger : AppColors.warning,
                          message: w.message,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          // Inline register tape + PSW strip
          InstrumentSection(
            title: vm.lastTrace ?? 'CPU State',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InlineSpecStrip(
                  items: [
                    (label: 'PC', value: _h4(vm.pc), accent: brand.primary),
                    (label: 'ACC', value: _h2(vm.acc), accent: AppColors.secondary),
                    (label: 'B', value: _h2(vm.b), accent: null),
                    (label: 'SP', value: _h2(vm.sp), accent: AppColors.info),
                    (label: 'MC', value: '${vm.totalCycles}', accent: null),
                  ],
                ),
                const SizedBox(height: 12),
                RegisterBitStrip(
                  title: 'PSW (0xD0) · Bank ${vm.registerBank}',
                  value: vm.psw,
                  changedMask: vm.lastPswChangedMask,
                  bitLabels: const ['CY', 'AC', 'F0', 'RS1', 'RS0', 'OV', '—', 'P'],
                ),
              ],
            ),
          ),
          // Recessed code editor well
          InstrumentSection(
            title: 'Assembly Source',
            trailing: Text(
              '${vm.elapsedUs.toStringAsFixed(2)} µs',
              style: AppTypography.mono.copyWith(fontSize: 11, color: brand.textMuted),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.scopeBg,
                borderRadius: AppRadius.brSm,
                border: Border.all(color: brand.border),
              ),
              child: TextField(
                controller: _editor,
                maxLines: 9,
                style: AppTypography.mono.copyWith(
                  fontSize: 12.5,
                  color: const Color(0xFFE2E8F0),
                ),
                decoration: const InputDecoration(
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.all(12),
                  hintText: 'ORG 0000H\nMOV A, #55H\nMOV P1, A\nSJMP \$',
                ),
              ),
            ),
          ),
          // PCB-silkscreen LED bar
          if (showBench)
            InstrumentSection(
              title: 'Virtual Port Bench (P${state.selectedLedPort})',
              trailing: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: state.selectedLedPort,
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
                    if (p != null) ctrl.setLedPort(p);
                  },
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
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
                        final floating = state.selectedLedPort == 0 &&
                            !vm.port0HasPullUp &&
                            pinLevel == 1;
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
                                          colors: [Colors.white, baseColor, baseColor.withValues(alpha: 0.7)],
                                          stops: const [0.0, 0.45, 1.0],
                                        )
                                      : null,
                                  color: lit ? null : const Color(0xFF1E293B),
                                  border: Border.all(
                                    color: lit ? baseColor : const Color(0xFF334155),
                                    width: 1.3,
                                  ),
                                  boxShadow: lit
                                      ? [BoxShadow(color: baseColor.withValues(alpha: 0.55), blurRadius: 8)]
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'P${state.selectedLedPort}.$bit',
                                style: AppTypography.mono.copyWith(
                                  fontSize: 9.5,
                                  color: const Color(0xFF94A3B8),
                                ),
                              ),
                              Text(
                                floating ? 'Z' : '$pinLevel',
                                style: AppTypography.mono.copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: floating ? const Color(0xFFF59E0B) : (lit ? baseColor : const Color(0xFF64748B)),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: SwitchListTile.adaptive(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Active-LOW Sink', style: TextStyle(fontSize: 12.5)),
                          value: vm.ledActiveLow,
                          onChanged: ctrl.setLedActiveLow,
                        ),
                      ),
                      Expanded(
                        child: SwitchListTile.adaptive(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: const Text('P0 Pull-Up', style: TextStyle(fontSize: 12.5)),
                          value: vm.port0HasPullUp,
                          onChanged: ctrl.setPort0PullUp,
                        ),
                      ),
                    ],
                  ),
                  if (vm.serialTxLog.isNotEmpty) ...[
                    const Divider(),
                    const SizedBox(height: 6),
                    Text(
                      'UART TX: "${String.fromCharCodes(vm.serialTxLog.map((b) => (b >= 32 && b < 127) ? b : 46))}"  (${vm.serialTxLog.map(_h2).join(' ')})',
                      style: AppTypography.mono.copyWith(fontSize: 12, color: brand.signalInfo),
                    ),
                  ],
                ],
              ),
            ),
          // Hex dump
          InstrumentSection(
            title: 'Internal RAM (00H–2FH)',
            showBottomDivider: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(6, (row) {
                final base = row * 8;
                final isBitArea = base >= 0x20 && base <= 0x2F;
                final bytes = List.generate(8, (c) => _h2(vm.iram[base + c])).join(' ');
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  color: isBitArea ? brand.primary.withValues(alpha: 0.08) : Colors.transparent,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text('${_h2(base)}H   $bytes', style: AppTypography.mono),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
