import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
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
        title: const Text('Save Experiment Snapshot'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Experiment name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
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
            notes: '${ctrl.vm.variant.label} · ${(ctrl.vm.crystalHz / 1e6).toStringAsFixed(4)} MHz',
            variantId: ctrl.vm.variant.id,
            crystalHz: ctrl.vm.crystalHz,
            asmSource: _editor.text,
            savedAtIso: DateTime.now().toIso8601String(),
          ),
        );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved "$name"')),
    );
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
        title: const Text('ASM Step Debugger'),
        actions: [
          IconButton(
            tooltip: 'Save snapshot',
            onPressed: _saveSnapshot,
            icon: const Icon(Icons.bookmark_add_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              FilledButton.icon(
                onPressed: () {
                  ctrl.assembleAndLoad(_editor.text);
                  _lastSyncedSource = _editor.text;
                },
                icon: const Icon(Icons.build_outlined, size: 18),
                label: const Text('Assemble'),
              ),
              OutlinedButton.icon(
                onPressed: vm.program.isValid ? ctrl.step : null,
                icon: const Icon(Icons.skip_next_rounded, size: 18),
                label: const Text('Step'),
              ),
              OutlinedButton.icon(
                onPressed: vm.program.isValid ? () => ctrl.run() : null,
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Run'),
              ),
              OutlinedButton.icon(
                onPressed: ctrl.reset,
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (vm.program.errors.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: WarningBanner(
                isFault: true,
                message: vm.program.errors
                    .map((e) => 'L${e.lineNumber}: ${e.message}')
                    .join('\n'),
              ),
            ),
          if (vm.lastError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: WarningBanner(isFault: true, message: vm.lastError!),
            ),
          if (showWarnings)
            ...vm.warnings.map(
              (w) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: WarningBanner(isFault: w.isFault, message: w.message),
              ),
            ),
          LabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vm.lastTrace ?? 'Ready',
                  style: AppTypography.mono.copyWith(
                    fontSize: 12,
                    color: brand.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: MetricTile(
                        label: 'PC',
                        value: '0x${_h4(vm.pc)}',
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: MetricTile(
                        label: 'ACC / B',
                        value: '${_h2(vm.acc)} / ${_h2(vm.b)}',
                        accent: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: MetricTile(
                        label: 'SP / DPTR',
                        value: '${_h2(vm.sp)} / ${_h4(vm.dptr)}',
                        accent: AppColors.info,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Cycles: ${vm.totalCycles} MC  ·  Elapsed: ${vm.elapsedUs.toStringAsFixed(2)} µs  ·  Bank ${vm.registerBank}',
                  style: AppTypography.mono.copyWith(
                    fontSize: 11.5,
                    color: brand.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          LabCard(
            child: RegisterBitStrip(
              title: 'PSW (0xD0)',
              value: vm.psw,
              changedMask: vm.lastPswChangedMask,
              bitLabels: const ['CY', 'AC', 'F0', 'RS1', 'RS0', 'OV', '—', 'P'],
            ),
          ),
          const SizedBox(height: 10),
          LabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('8051 Assembly Source', style: AppTypography.titleMd),
                const SizedBox(height: 6),
                TextField(
                  controller: _editor,
                  maxLines: 9,
                  style: AppTypography.mono.copyWith(fontSize: 12.5),
                  decoration: const InputDecoration(
                    hintText: 'ORG 0000H\nMOV A, #55H\nMOV P1, A\nSJMP \$',
                  ),
                ),
              ],
            ),
          ),
          if (showBench) ...[
            const SizedBox(height: 10),
            LabCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text('Virtual LED Bar',
                            style: AppTypography.titleMd),
                      ),
                      DropdownButton<int>(
                        value: state.selectedLedPort,
                        underline: const SizedBox.shrink(),
                        items: List.generate(
                          4,
                          (p) => DropdownMenuItem(value: p, child: Text('P$p')),
                        ),
                        onChanged: (p) {
                          if (p != null) ctrl.setLedPort(p);
                        },
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      FilterChip(
                        label: Text(vm.ledActiveLow
                            ? 'Active-LOW (Sink)'
                            : 'Active-HIGH (Source)'),
                        selected: vm.ledActiveLow,
                        onSelected: ctrl.setLedActiveLow,
                      ),
                      FilterChip(
                        label: Text(vm.port0HasPullUp
                            ? 'P0 Pull-Up ON'
                            : 'P0 Pull-Up OFF'),
                        selected: vm.port0HasPullUp,
                        onSelected: ctrl.setPort0PullUp,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(8, (i) {
                      final bit = 7 - i;
                      final pinLevel = (portByte >> bit) & 1;
                      final floating = state.selectedLedPort == 0 &&
                          !vm.port0HasPullUp &&
                          pinLevel == 1;
                      final lit = floating
                          ? false
                          : (vm.ledActiveLow ? pinLevel == 0 : pinLevel == 1);
                      final color = floating
                          ? AppColors.warning
                          : lit
                              ? (vm.ledActiveLow
                                  ? brand.signalHigh
                                  : brand.secondary)
                              : brand.border;
                      return Expanded(
                        child: Column(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: lit
                                    ? color
                                    : color.withValues(alpha: 0.25),
                                border: Border.all(color: color, width: 1.5),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'b$bit',
                              style: AppTypography.mono.copyWith(fontSize: 10),
                            ),
                            Text(
                              floating ? 'Z' : '$pinLevel',
                              style: AppTypography.mono.copyWith(
                                fontSize: 10,
                                color: floating
                                    ? brand.secondary
                                    : brand.textMuted,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                  if (vm.serialTxLog.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Divider(),
                    const SizedBox(height: 6),
                    Text(
                      'UART TX: "${String.fromCharCodes(vm.serialTxLog.map((b) => (b >= 32 && b < 127) ? b : 46))}"  (${vm.serialTxLog.map(_h2).join(' ')})',
                      style: AppTypography.mono.copyWith(color: brand.signalInfo),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          LabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('IRAM (00H–2FH · Bit Area 20H–2FH Highlighted)',
                    style: AppTypography.titleMd),
                const SizedBox(height: 8),
                ...List.generate(6, (row) {
                  final base = row * 8;
                  final isBitArea = base >= 0x20 && base <= 0x2F;
                  final bytes = List.generate(
                    8,
                    (c) => _h2(vm.iram[base + c]),
                  ).join(' ');
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: isBitArea
                          ? brand.primary.withValues(alpha: 0.08)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${_h2(base)}H:  $bytes',
                        style: AppTypography.mono,
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
