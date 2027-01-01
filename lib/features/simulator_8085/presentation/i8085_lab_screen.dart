import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../learn/domain/i8085_learn_data.dart';
import '../domain/i8085_assembler.dart';
import '../domain/i8085_models.dart';
import '../domain/i8085_vm.dart';

enum _I8085Tab { debugger, intIo, hexDisasm, isaRef }

class I8085LabScreen extends StatefulWidget {
  const I8085LabScreen({super.key});

  @override
  State<I8085LabScreen> createState() => _I8085LabScreenState();
}

class _I8085LabScreenState extends State<I8085LabScreen> {
  final I8085Vm _vm = I8085Vm();
  late final TextEditingController _editor;
  I8085Scenario _scenario = I8085Scenarios.all.first;
  I8085AssemblyResult _asm = I8085Assembler.assemble(I8085Scenarios.all.first.source);
  _I8085Tab _tab = _I8085Tab.debugger;
  String _isaQuery = '';
  int _inPort00 = 0x00;

  @override
  void initState() {
    super.initState();
    _editor = TextEditingController(text: _scenario.source.trim());
    _vm.loadAssembly(_asm);
  }

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  String _h2(int v) =>
      (v & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0');
  String _h4(int v) =>
      (v & 0xFFFF).toRadixString(16).toUpperCase().padLeft(4, '0');

  void _assembleAndLoad() {
    final res = I8085Assembler.assemble(_editor.text);
    setState(() {
      _asm = res;
      if (res.isSuccess) {
        _vm.loadAssembly(res);
      }
    });
  }

  void _loadScenario(I8085Scenario s) {
    _editor.text = s.source.trim();
    final res = I8085Assembler.assemble(s.source);
    setState(() {
      _scenario = s;
      _asm = res;
      _vm.loadAssembly(res);
    });
  }

  void _toggleInPortBit(int bit) {
    setState(() {
      _inPort00 ^= (1 << bit);
      _vm.ioPorts[0] = _inPort00 & 0xFF;
    });
  }

  @override
  Widget build(BuildContext context) {
    final flags = FeatureFlagService.instance;
    final availableTabs = [
      _I8085Tab.debugger,
      if (!flags.isInitialized || flags.isEnabled('i8085_lab:interrupts'))
        _I8085Tab.intIo,
      if (!flags.isInitialized || flags.isEnabled('i8085_lab:intelHex'))
        _I8085Tab.hexDisasm,
      if (!flags.isInitialized || flags.isEnabled('i8085_lab:isaRef'))
        _I8085Tab.isaRef,
    ];
    final activeTab =
        availableTabs.contains(_tab) ? _tab : _I8085Tab.debugger;

    return Scaffold(
      appBar: AppBar(title: const Text('8085A Microprocessor Lab')),
      body: Column(
        children: [
          UnderlineTabStrip<_I8085Tab>(
            options: availableTabs,
            selected: activeTab,
            labelBuilder: (t) => switch (t) {
              _I8085Tab.debugger => 'Debugger',
              _I8085Tab.intIo => 'INT & I/O',
              _I8085Tab.hexDisasm => 'HEX / Disasm',
              _I8085Tab.isaRef => 'ISA Ref',
            },
            onSelected: (t) => setState(() => _tab = t),
          ),
          Expanded(
            child: switch (activeTab) {
              _I8085Tab.debugger => _buildDebuggerTab(),
              _I8085Tab.intIo => _buildIntIoTab(),
              _I8085Tab.hexDisasm => _buildHexDisasmTab(),
              _I8085Tab.isaRef => _buildIsaRefTab(),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDebuggerTab() {
    final brand = context.brand;
    final okColor = AppColors.adaptForDark(AppColors.success, isDark: brand.isDark);
    final warnColor = AppColors.adaptForDark(AppColors.warning, isDark: brand.isDark);

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        InstrumentSection(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InstrumentDropdown<I8085Scenario>(
                label: '8085A Scenario',
                value: _scenario,
                items: I8085Scenarios.all,
                labelBuilder: (s) => s.title,
                onChanged: _loadScenario,
              ),
              const SizedBox(height: 6),
              Text(_scenario.subtitle, style: AppTypography.bodySm),
              const SizedBox(height: 12),
              InlineSpecStrip(
                items: [
                  (label: 'PC', value: '${_h4(_vm.pc)}H', accent: brand.primary),
                  (label: 'SP', value: '${_h4(_vm.sp)}H', accent: null),
                  (label: 'T-States', value: '${_vm.tStates}', accent: brand.secondary),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _regBadge('A', _h2(_vm.a)),
                  _regBadge('B', _h2(_vm.b)),
                  _regBadge('C', _h2(_vm.c)),
                  _regBadge('D', _h2(_vm.d)),
                  _regBadge('E', _h2(_vm.e)),
                  _regBadge('H', _h2(_vm.h)),
                  _regBadge('L', _h2(_vm.l)),
                  _regBadge('F', _h2(_vm.f)),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _flagCell('S', _vm.signFlag),
                  _flagCell('Z', _vm.zeroFlag),
                  _flagCell('AC', _vm.auxCarryFlag),
                  _flagCell('P', _vm.parityFlag),
                  _flagCell('CY', _vm.carryFlag),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _vm.lastAction,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.mono.copyWith(
                        fontSize: 11.5,
                        color: _vm.halted ? warnColor : okColor,
                      ),
                    ),
                  ),
                  Text(
                    'IO/M#=${_vm.ioM} S1=${_vm.s1} S0=${_vm.s0}',
                    style: AppTypography.mono.copyWith(
                      fontSize: 10.5,
                      color: brand.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        InstrumentSection(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  FilledButton.icon(
                    onPressed: () {
                      _assembleAndLoad();
                      if (_asm.isSuccess) {
                        setState(() => _vm.runUntilHalt());
                      }
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: const Text('Run'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _vm.halted
                        ? null
                        : () => setState(() => _vm.step()),
                    icon: const Icon(Icons.skip_next_rounded, size: 18),
                    label: const Text('Step'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _vm.canStepBack
                        ? () => setState(() => _vm.stepBack())
                        : null,
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: const Text('Back'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => setState(() => _vm.reset()),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Reset'),
                  ),
                ],
              ),
              if (!_asm.isSuccess) ...[
                const SizedBox(height: 10),
                AccentCallout(
                  title: 'Assembly Error',
                  message: _asm.errors.join('\n'),
                  color: AppColors.danger,
                ),
              ],
              if (_vm.warnings.isNotEmpty) ...[
                const SizedBox(height: 10),
                AccentCallout(
                  title: 'Hardware / Flag Notice',
                  message: _vm.warnings.last,
                  color: AppColors.warning,
                ),
              ],
              const SizedBox(height: 10),
              Text(
                '8085A ASSEMBLY SOURCE',
                style: AppTypography.label.copyWith(
                  fontSize: 10,
                  letterSpacing: 0.7,
                  color: brand.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _editor,
                maxLines: 10,
                style: AppTypography.mono.copyWith(fontSize: 12.5, height: 1.45),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: brand.surfaceCard,
                  border: OutlineInputBorder(
                    borderRadius: AppRadius.brSm,
                    borderSide: BorderSide(color: brand.border),
                  ),
                  contentPadding: const EdgeInsets.all(10),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _assembleAndLoad,
                  icon: const Icon(Icons.build_rounded, size: 16),
                  label: const Text('Assemble & Load'),
                ),
              ),
            ],
          ),
        ),
        InstrumentSection(
          title: 'Memory Watch (2050H–2063H)',
          showBottomDivider: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(16, (i) {
              final addr = 0x2050 + i;
              return _regBadge(_h4(addr), _h2(_vm.memory[addr]));
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildIntIoTab() {
    final brand = context.brand;
    final out00 = _vm.ioPorts[0];
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        InstrumentSection(
          title: 'Interrupt Controller (TRAP > 7.5 > 6.5 > 5.5)',
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InlineSpecStrip(
                items: [
                  (
                    label: 'INTE',
                    value: _vm.interruptEnabled ? 'EI (1)' : 'DI (0)',
                    accent: _vm.interruptEnabled ? AppColors.success : AppColors.warning,
                  ),
                  (
                    label: 'SOD',
                    value: _vm.sod ? 'HIGH' : 'LOW',
                    accent: _vm.sod ? AppColors.success : null,
                  ),
                  (
                    label: 'Cycle',
                    value: _vm.machineCycleLabel,
                    accent: brand.secondary,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _flagCell('M7.5', _vm.mask75),
                  _flagCell('M6.5', _vm.mask65),
                  _flagCell('M5.5', _vm.mask55),
                  _flagCell('P7.5', _vm.pending75),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  FilledButton.tonal(
                    onPressed: () =>
                        setState(() => _vm.triggerInterrupt(I8085InterruptType.trap)),
                    child: const Text('Pulse TRAP'),
                  ),
                  FilledButton.tonal(
                    onPressed: () =>
                        setState(() => _vm.triggerInterrupt(I8085InterruptType.rst75)),
                    child: const Text('Pulse RST 7.5'),
                  ),
                  FilledButton.tonal(
                    onPressed: () =>
                        setState(() => _vm.triggerInterrupt(I8085InterruptType.rst65)),
                    child: const Text('Pulse RST 6.5'),
                  ),
                  FilledButton.tonal(
                    onPressed: () =>
                        setState(() => _vm.triggerInterrupt(I8085InterruptType.rst55)),
                    child: const Text('Pulse RST 5.5'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('SID Input Pin (read by RIM A.7)'),
                value: _vm.sid,
                onChanged: (v) => setState(() => _vm.sid = v),
              ),
            ],
          ),
        ),
        InstrumentSection(
          title: 'I/O Port 00H (IN / OUT Virtual LEDs)',
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PORT 00H = ${_h2(out00)}H (${out00.toRadixString(2).padLeft(8, '0')}B)',
                style: AppTypography.mono.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: brand.primary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(8, (i) {
                  final bit = 7 - i;
                  final on = ((out00 >> bit) & 1) == 1;
                  return InkWell(
                    onTap: () => _toggleInPortBit(bit),
                    child: Container(
                      width: 38,
                      height: 44,
                      decoration: BoxDecoration(
                        color: on
                            ? AppColors.adaptForDark(AppColors.success, isDark: brand.isDark)
                                .withValues(alpha: brand.isDark ? 0.28 : 0.16)
                            : brand.surfaceCard,
                        border: Border.all(
                          color: on
                              ? AppColors.adaptForDark(AppColors.success, isDark: brand.isDark)
                              : brand.border,
                        ),
                        borderRadius: AppRadius.brSm,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            on ? '1' : '0',
                            style: AppTypography.mono.copyWith(
                              fontWeight: FontWeight.w700,
                              color: on
                                  ? AppColors.adaptForDark(AppColors.success, isDark: brand.isDark)
                                  : brand.textMuted,
                            ),
                          ),
                          Text('D$bit', style: AppTypography.mono.copyWith(fontSize: 9.5)),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        InstrumentSection(
          title: 'Status Decoder (IO/M# · S1 · S0)',
          showBottomDivider: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            children: I8085LearnData.machineCycles
                .map(
                  (mc) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 66,
                          child: Text(
                            '${mc.ioM}  ${mc.s1}  ${mc.s0}',
                            style: AppTypography.mono.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: brand.secondary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(mc.name, style: AppTypography.titleMd.copyWith(fontSize: 13)),
                              Text(mc.description, style: AppTypography.bodySm),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildHexDisasmTab() {
    final brand = context.brand;
    final hex = _vm.exportIntelHex();
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        InstrumentSection(
          title: 'Intel HEX Output (I8HEX)',
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: brand.surfaceCard,
                  border: Border.all(color: brand.border),
                  borderRadius: AppRadius.brSm,
                ),
                child: SelectableText(
                  hex,
                  style: AppTypography.mono.copyWith(fontSize: 11.5, height: 1.45),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: hex));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Intel HEX copied')),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Copy HEX'),
                ),
              ),
            ],
          ),
        ),
        InstrumentSection(
          title: 'Disassembly Listing',
          showBottomDivider: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            children: _asm.lines.map((line) {
              final active = line.address == _vm.pc;
              final bytesHex = line.bytes.map(_h2).join(' ').padRight(8);
              final decoded =
                  I8085Disassembler.decodeAt(_vm.memory, line.address).mnemonic;
              return Container(
                padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 6),
                color: active
                    ? brand.primary.withValues(alpha: brand.isDark ? 0.16 : 0.1)
                    : Colors.transparent,
                child: Row(
                  children: [
                    Text(
                      _h4(line.address),
                      style: AppTypography.mono.copyWith(
                        fontSize: 11.5,
                        color: active ? brand.primary : brand.textMuted,
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 68,
                      child: Text(
                        bytesHex,
                        style: AppTypography.mono.copyWith(
                          fontSize: 11,
                          color: brand.secondary,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        decoded,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.mono.copyWith(
                          fontSize: 12,
                          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildIsaRefTab() {
    final brand = context.brand;
    final q = _isaQuery.trim().toLowerCase();
    final entries = I8085LearnData.isaReference.where((e) {
      if (q.isEmpty) return true;
      return e.mnemonic.toLowerCase().contains(q) ||
          e.group.toLowerCase().contains(q) ||
          e.summary.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        TextField(
          onChanged: (v) => setState(() => _isaQuery = v),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Filter 8085A instructions (e.g. DAD, SIM, INX)...',
            isDense: true,
          ),
        ),
        const SizedBox(height: 10),
        ...entries.map(
          (e) => Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: brand.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        e.mnemonic,
                        style: AppTypography.mono.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: brand.primary,
                        ),
                      ),
                    ),
                    Text(
                      '${e.bytes}B · ${e.cycles}',
                      style: AppTypography.mono.copyWith(
                        fontSize: 11,
                        color: brand.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(e.summary, style: AppTypography.bodySm),
                Text(
                  'Flags: ${e.flags} · Group: ${e.group}',
                  style: AppTypography.mono.copyWith(
                    fontSize: 10.5,
                    color: brand.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _regBadge(String label, String value) {
    final brand = context.brand;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: brand.surfaceCard,
        border: Border.all(color: brand.border),
        borderRadius: AppRadius.brSm,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label ',
            style: AppTypography.mono.copyWith(
              fontSize: 10.5,
              color: brand.textMuted,
            ),
          ),
          Text(
            value,
            style: AppTypography.mono.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: brand.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _flagCell(String name, bool set) {
    final brand = context.brand;
    final fg = set
        ? AppColors.adaptForDark(AppColors.success, isDark: brand.isDark)
        : brand.textMuted;
    return Container(
      margin: const EdgeInsets.only(right: 6),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: set ? fg.withValues(alpha: brand.isDark ? 0.2 : 0.12) : brand.surfaceCard,
        border: Border.all(color: set ? fg : brand.border),
        borderRadius: AppRadius.brSm,
      ),
      child: Text(
        '$name:${set ? '1' : '0'}',
        style: AppTypography.mono.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
