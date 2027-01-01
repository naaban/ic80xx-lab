import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../domain/i8255_engine.dart';

enum _I8255Tab { controlWord, ports, bsrBus }

class I8255LabScreen extends StatefulWidget {
  const I8255LabScreen({super.key});

  @override
  State<I8255LabScreen> createState() => _I8255LabScreenState();
}

class _I8255LabScreenState extends State<I8255LabScreen> {
  I8255State _state = I8255State.reset();
  _I8255Tab _tab = _I8255Tab.controlWord;

  int _groupAMode = 0;
  int _groupBMode = 0;
  bool _paInput = false;
  bool _pcuInput = false;
  bool _pbInput = false;
  bool _pclInput = false;
  int _bsrBit = 0;
  bool _bsrSet = true;

  String _h2(int v) =>
      '${(v & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0')}H';
  String _b8(int v) => (v & 0xFF).toRadixString(2).padLeft(8, '0');

  int get _builderCw => I8255Engine.buildIoControlWord(
        groupAMode: _groupAMode,
        portAInput: _paInput,
        portCUpperInput: _pcuInput,
        groupBMode: _groupBMode,
        portBInput: _pbInput,
        portCLowerInput: _pclInput,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('8255A PPI Lab')),
      body: Column(
        children: [
          UnderlineTabStrip<_I8255Tab>(
            options: _I8255Tab.values,
            selected: _tab,
            labelBuilder: (t) => switch (t) {
              _I8255Tab.controlWord => 'Control Word',
              _I8255Tab.ports => 'Ports A/B/C',
              _I8255Tab.bsrBus => 'BSR & Bus',
            },
            onSelected: (t) => setState(() => _tab = t),
          ),
          Expanded(
            child: switch (_tab) {
              _I8255Tab.controlWord => _buildControlWordTab(),
              _I8255Tab.ports => _buildPortsTab(),
              _I8255Tab.bsrBus => _buildBsrBusTab(),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildControlWordTab() {
    final brand = context.brand;
    final cw = _builderCw;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        InstrumentSection(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InlineSpecStrip(
                items: [
                  (label: 'Active CW', value: _h2(_state.controlWord), accent: brand.primary),
                  (label: 'Builder', value: _h2(cw), accent: brand.secondary),
                  (label: 'Binary', value: _b8(cw), accent: null),
                ],
              ),
              const SizedBox(height: 8),
              Text(_state.lastOperation, style: AppTypography.bodySm),
              if (_state.warning != null) ...[
                const SizedBox(height: 8),
                AccentCallout(
                  title: '8255A Hardware Notice',
                  message: _state.warning!,
                  color: AppColors.warning,
                ),
              ],
            ],
          ),
        ),
        InstrumentSection(
          title: 'I/O Mode Control Word Builder (D7 = 1)',
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InstrumentDropdown<int>(
                label: 'Group A Mode (D6:D5)',
                value: _groupAMode,
                items: const [0, 1, 2],
                labelBuilder: (m) => switch (m) {
                  0 => 'Mode 0 — Basic I/O',
                  1 => 'Mode 1 — Strobed I/O',
                  _ => 'Mode 2 — Bidirectional Bus',
                },
                onChanged: (m) => setState(() => _groupAMode = m),
              ),
              const SizedBox(height: 10),
              InstrumentDropdown<int>(
                label: 'Group B Mode (D2)',
                value: _groupBMode,
                items: const [0, 1],
                labelBuilder: (m) =>
                    m == 0 ? 'Mode 0 — Basic I/O' : 'Mode 1 — Strobed I/O',
                onChanged: (m) => setState(() => _groupBMode = m),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Port A (D4): Input'),
                subtitle: Text(_paInput ? '1 = Input' : '0 = Output'),
                value: _paInput,
                onChanged: (v) => setState(() => _paInput = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Port C Upper PC7–PC4 (D3): Input'),
                subtitle: Text(_pcuInput ? '1 = Input' : '0 = Output'),
                value: _pcuInput,
                onChanged: (v) => setState(() => _pcuInput = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Port B (D1): Input'),
                subtitle: Text(_pbInput ? '1 = Input' : '0 = Output'),
                value: _pbInput,
                onChanged: (v) => setState(() => _pbInput = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Port C Lower PC3–PC0 (D0): Input'),
                subtitle: Text(_pclInput ? '1 = Input' : '0 = Output'),
                value: _pclInput,
                onChanged: (v) => setState(() => _pclInput = v),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: () => setState(
                      () => _state = I8255Engine.writeControlWord(_state, cw),
                    ),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text('Write ${_h2(cw)}'),
                  ),
                  OutlinedButton(
                    onPressed: () => setState(() => _state = I8255State.reset()),
                    child: const Text('Pulse RESET (9BH)'),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      final asm = 'MVI A, ${_h2(cw)}\nOUT 03H ; 8255A CW';
                      Clipboard.setData(ClipboardData(text: asm));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('8085A CW snippet copied')),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy ASM'),
                  ),
                ],
              ),
            ],
          ),
        ),
        InstrumentSection(
          title: 'Active Configuration Summary',
          showBottomDivider: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Group A: ${_state.groupAModeLabel}', style: AppTypography.bodyMd),
              Text('Group B: ${_state.groupBModeLabel}', style: AppTypography.bodyMd),
              const SizedBox(height: 4),
              Text(
                'PA: ${_state.portAIsInput ? "IN" : "OUT"} · PB: ${_state.portBIsInput ? "IN" : "OUT"} · PCU: ${_state.portCUpperIsInput ? "IN" : "OUT"} · PCL: ${_state.portCLowerIsInput ? "IN" : "OUT"}',
                style: AppTypography.mono.copyWith(fontSize: 12, color: brand.secondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPortsTab() {
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        _portSection('Port A (A1=0, A0=0)', 0, _state.portA, _state.portAIsInput),
        _portSection('Port B (A1=0, A0=1)', 1, _state.portB, _state.portBIsInput),
        _portSection(
          'Port C (A1=1, A0=0)',
          2,
          _state.portC,
          _state.portCUpperIsInput || _state.portCLowerIsInput,
        ),
        if (_state.warning != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: AccentCallout(
              title: 'Port Notice',
              message: _state.warning!,
              color: AppColors.warning,
            ),
          ),
      ],
    );
  }

  Widget _portSection(String title, int portIdx, int value, bool isInput) {
    final brand = context.brand;
    final ok = AppColors.adaptForDark(AppColors.success, isDark: brand.isDark);
    return InstrumentSection(
      title: '$title — ${isInput ? "INPUT" : "OUTPUT"} (${_h2(value)})',
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: List.generate(8, (i) {
          final bit = 7 - i;
          final on = ((value >> bit) & 1) == 1;
          return InkWell(
            onTap: () => setState(
              () => _state = I8255Engine.writePort(_state, portIdx, value ^ (1 << bit)),
            ),
            child: Container(
              width: 38,
              height: 44,
              decoration: BoxDecoration(
                color: on ? ok.withValues(alpha: brand.isDark ? 0.25 : 0.14) : brand.surfaceCard,
                border: Border.all(color: on ? ok : brand.border),
                borderRadius: AppRadius.brSm,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    on ? '1' : '0',
                    style: AppTypography.mono.copyWith(
                      fontWeight: FontWeight.w700,
                      color: on ? ok : brand.textMuted,
                    ),
                  ),
                  Text('D$bit', style: AppTypography.mono.copyWith(fontSize: 9.5)),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildBsrBusTab() {
    final brand = context.brand;
    final bsrCw = I8255Engine.buildBsrControlWord(bit: _bsrBit, setHigh: _bsrSet);
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        InstrumentSection(
          title: 'BSR Mode — Single Port C Bit Control (D7 = 0)',
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InstrumentDropdown<int>(
                label: 'Select Port C Bit (D3:D1)',
                value: _bsrBit,
                items: List.generate(8, (i) => i),
                labelBuilder: (b) => 'PC$b',
                onChanged: (b) => setState(() => _bsrBit = b),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('D0 = ${_bsrSet ? "1 (Set PC$_bsrBit HIGH)" : "0 (Reset PC$_bsrBit LOW)"}'),
                value: _bsrSet,
                onChanged: (v) => setState(() => _bsrSet = v),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonal(
                    onPressed: () => setState(
                      () => _state = I8255Engine.writeControlWord(_state, bsrCw),
                    ),
                    child: Text('Execute BSR (${_h2(bsrCw)})'),
                  ),
                  OutlinedButton(
                    onPressed: () => setState(
                      () => _state = I8255Engine.readControlRegisterWarning(_state),
                    ),
                    child: const Text('Test Illegal CW Read'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Port C = ${_h2(_state.portC)} (${_b8(_state.portC)}B)',
                style: AppTypography.mono.copyWith(fontSize: 12, color: brand.primary),
              ),
              if (_state.warning != null) ...[
                const SizedBox(height: 8),
                AccentCallout(
                  title: '8255A Warning',
                  message: _state.warning!,
                  color: AppColors.danger,
                ),
              ],
            ],
          ),
        ),
        InstrumentSection(
          title: 'Register Decode Table (A1 A0 CS# RD# WR#)',
          showBottomDivider: false,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            children: I8255Engine.busTable
                .map(
                  (r) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 112,
                          child: Text(
                            '${r.a1}${r.a0} CS=${r.csLow ? 0 : 1} R=${r.rdLow ? 0 : 1} W=${r.wrLow ? 0 : 1}',
                            style: AppTypography.mono.copyWith(
                              fontSize: 10.5,
                              color: brand.secondary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(r.action, style: AppTypography.bodySm),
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
}
