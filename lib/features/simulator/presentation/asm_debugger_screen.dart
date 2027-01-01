import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/engine/mcs51_disassembler.dart';
import '../domain/models/ic80xx_models.dart';
import 'simulator_providers.dart';
import 'widgets/asm_code_editor.dart';
import 'widgets/virtual_bench_panel.dart';

class AsmDebuggerScreen extends ConsumerStatefulWidget {
  const AsmDebuggerScreen({super.key});

  @override
  ConsumerState<AsmDebuggerScreen> createState() => _AsmDebuggerScreenState();
}

class _AsmDebuggerScreenState extends ConsumerState<AsmDebuggerScreen> {
  late final Mcs51SyntaxController _editor;
  final TextEditingController _hexImportCtrl = TextEditingController();
  String _lastSyncedSource = '';
  int _activeTab = 0;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(asmLabProvider).source;
    _lastSyncedSource = initial;
    _editor = Mcs51SyntaxController(text: initial);
  }

  @override
  void dispose() {
    _editor.dispose();
    _hexImportCtrl.dispose();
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
    final showStepBack = flags.isEnabled('asm_debugger:stepBack');
    final showHex = flags.isEnabled('asm_debugger:intelHex');
    final showDisasm = flags.isEnabled('asm_debugger:disassembler');

    final tabs = <(int, String)>[
      (0, 'Source'),
      if (showBench) (1, 'Bench'),
      (2, 'Memory'),
      if (showHex) (3, 'HEX'),
      if (showDisasm) (4, 'Disasm'),
    ];
    final currentTab = tabs.any((t) => t.$1 == _activeTab) ? _activeTab : 0;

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
      body: Column(
        children: [
          // Single-row compact IDE debug toolbar
          InstrumentSection(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            child: Row(
              children: [
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(56, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.brSm),
                  ),
                  onPressed: () {
                    ctrl.assembleAndLoad(_editor.text);
                    _lastSyncedSource = _editor.text;
                  },
                  child: const Text('Asm', style: TextStyle(fontSize: 12.5)),
                ),
                const SizedBox(width: 5),
                if (showStepBack) ...[
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(40, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: const RoundedRectangleBorder(borderRadius: AppRadius.brSm),
                    ),
                    onPressed: vm.canStepBack ? ctrl.stepBack : null,
                    child: const Icon(Icons.undo_rounded, size: 17),
                  ),
                  const SizedBox(width: 5),
                ],
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      shape: const RoundedRectangleBorder(borderRadius: AppRadius.brSm),
                    ),
                    onPressed: vm.program.isValid ? ctrl.step : null,
                    child: const Text('Step', style: TextStyle(fontSize: 12.5)),
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      shape: const RoundedRectangleBorder(borderRadius: AppRadius.brSm),
                    ),
                    onPressed: vm.program.isValid ? () => ctrl.run() : null,
                    child: const Text('Run', style: TextStyle(fontSize: 12.5)),
                  ),
                ),
                const SizedBox(width: 5),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(40, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: const RoundedRectangleBorder(borderRadius: AppRadius.brSm),
                  ),
                  onPressed: ctrl.reset,
                  child: const Icon(Icons.restart_alt_rounded, size: 17),
                ),
              ],
            ),
          ),
          // Inline register tape + delta explanation
          InstrumentSection(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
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
                const SizedBox(height: 6),
                Text(
                  vm.lastTrace ?? 'Ready',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.mono.copyWith(fontSize: 11, color: brand.primary),
                ),
                if (vm.lastDelta != null)
                  Text(
                    vm.lastDelta!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.mono.copyWith(fontSize: 10.5, color: brand.textMuted),
                  ),
              ],
            ),
          ),
          UnderlineTabStrip<int>(
            options: tabs.map((t) => t.$1).toList(),
            selected: currentTab,
            labelBuilder: (id) => tabs.firstWhere((t) => t.$1 == id).$2,
            onSelected: (id) => setState(() => _activeTab = id),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                if (vm.program.errors.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AccentCallout(
                      color: AppColors.danger,
                      message: vm.program.errors.map((e) => 'L${e.lineNumber}: ${e.message}').join('\n'),
                    ),
                  ),
                if (showWarnings)
                  ...vm.warnings.map(
                    (w) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AccentCallout(
                        color: w.isFault ? AppColors.danger : AppColors.warning,
                        message: w.message,
                      ),
                    ),
                  ),
                if (currentTab == 0) ...[
                  RegisterBitStrip(
                    title: 'PSW (0xD0) · Bank ${vm.registerBank}',
                    value: vm.psw,
                    changedMask: vm.lastPswChangedMask,
                    bitLabels: const ['CY', 'AC', 'F0', 'RS1', 'RS0', 'OV', '—', 'P'],
                  ),
                  const SizedBox(height: 12),
                  AsmCodeEditor(
                    controller: _editor,
                    breakpoints: vm.breakpoints,
                    activeLine: vm.currentInstruction?.lineNumber,
                    onToggleBreakpoint: ctrl.toggleBreakpoint,
                  ),
                ],
                if (currentTab == 1) VirtualBenchPanel(state: state, ctrl: ctrl),
                if (currentTab == 2) _buildMemoryView(brand, vm),
                if (currentTab == 3) _buildHexView(brand, vm, ctrl),
                if (currentTab == 4) _buildDisasmView(brand, vm),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemoryView(BrandThemeExtension brand, dynamic vm) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('INTERNAL RAM (00H–3FH · Bit Area 20H–2FH Shaded)',
            style: AppTypography.label.copyWith(color: brand.textMuted)),
        const SizedBox(height: 8),
        ...List.generate(8, (row) {
          final base = row * 8;
          final isBitArea = base >= 0x20 && base <= 0x2F;
          final bytes = List.generate(8, (c) => _h2(vm.iram[base + c] as int)).join(' ');
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            color: isBitArea ? brand.primary.withValues(alpha: 0.09) : Colors.transparent,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('${_h2(base)}H   $bytes', style: AppTypography.mono),
            ),
          );
        }),
        if ((vm.xram as Map).isNotEmpty) ...[
          const SizedBox(height: 14),
          Text('EXTERNAL RAM (MOVX)',
              style: AppTypography.label.copyWith(color: brand.textMuted)),
          const SizedBox(height: 6),
          ...(vm.xram as Map<int, int>).entries.map(
                (e) => Text('${_h4(e.key)}H : ${_h2(e.value)}H', style: AppTypography.mono),
              ),
        ],
      ],
    );
  }

  Widget _buildHexView(BrandThemeExtension brand, dynamic vm, AsmLabController ctrl) {
    final hexStr = vm.exportIntelHex() as String;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('GENERATED INTEL HEX (I8HEX)',
            style: AppTypography.label.copyWith(color: brand.textMuted)),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.scopeBg,
            borderRadius: AppRadius.brSm,
            border: Border.all(color: brand.border),
          ),
          child: SelectableText(
            hexStr,
            style: AppTypography.mono.copyWith(fontSize: 11.5, color: const Color(0xFF4ADE80)),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: hexStr));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Copied Intel HEX')),
            );
          },
          icon: const Icon(Icons.copy, size: 16),
          label: const Text('Copy HEX'),
        ),
        const SizedBox(height: 16),
        Text('IMPORT & DISASSEMBLE INTEL HEX',
            style: AppTypography.label.copyWith(color: brand.textMuted)),
        const SizedBox(height: 6),
        TextField(
          controller: _hexImportCtrl,
          maxLines: 4,
          style: AppTypography.mono.copyWith(fontSize: 11.5),
          decoration: const InputDecoration(hintText: ':02000000745535\n:00000001FF'),
        ),
        const SizedBox(height: 8),
        FilledButton.tonal(
          onPressed: () {
            final res = ctrl.loadIntelHex(_hexImportCtrl.text);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  res.isValid
                      ? 'Loaded ${res.memory.length} bytes (${res.recordCount} records)'
                      : 'HEX error: ${res.errors.first}',
                ),
              ),
            );
          },
          child: const Text('Load HEX into ROM'),
        ),
      ],
    );
  }

  Widget _buildDisasmView(BrandThemeExtension brand, dynamic vm) {
    final lines = Mcs51Disassembler.disassemble(vm.program.dataTable as Map<int, int>);
    if (lines.isEmpty) {
      return const AppEmptyState(
        icon: Icons.memory_outlined,
        title: 'No ROM Bytes',
        message: 'Assemble a program or import Intel HEX to view disassembly.',
      );
    }
    return Column(
      children: lines.map((line) {
        final isPc = line.address == (vm.pc as int);
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: isPc ? brand.primary.withValues(alpha: 0.14) : Colors.transparent,
            border: Border(bottom: BorderSide(color: brand.border.withValues(alpha: 0.45))),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                child: Text(
                  line.addressHex,
                  style: AppTypography.mono.copyWith(
                    fontSize: 11.5,
                    color: isPc ? brand.primary : brand.textMuted,
                    fontWeight: isPc ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              SizedBox(
                width: 78,
                child: Text(
                  line.bytesHex,
                  style: AppTypography.mono.copyWith(
                    fontSize: 11,
                    color: const Color(0xFFF59E0B),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  line.mnemonic,
                  style: AppTypography.mono.copyWith(
                    fontSize: 12,
                    fontWeight: isPc ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
