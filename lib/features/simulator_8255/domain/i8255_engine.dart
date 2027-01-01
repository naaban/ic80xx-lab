import 'package:equatable/equatable.dart';

/// Intel 8255A Programmable Peripheral Interface (PPI) pure-Dart model.
class I8255State extends Equatable {
  const I8255State({
    required this.controlWord,
    required this.portA,
    required this.portB,
    required this.portC,
    required this.lastOperation,
    this.warning,
  });

  /// Power-on / RESET default: 0x9B (all ports Mode 0 Input).
  factory I8255State.reset() => const I8255State(
        controlWord: 0x9B,
        portA: 0x00,
        portB: 0x00,
        portC: 0x00,
        lastOperation: 'RESET (active-HIGH) → PA/PB/PC all Input (Mode 0, 9BH)',
      );

  final int controlWord;
  final int portA;
  final int portB;
  final int portC;
  final String lastOperation;
  final String? warning;

  int get groupAMode {
    final bits = (controlWord >> 5) & 0x03;
    if (bits == 0) return 0;
    if (bits == 1) return 1;
    return 2; // 10 or 11 => Mode 2 (Bidirectional Bus)
  }

  int get groupBMode => ((controlWord >> 2) & 0x01) == 0 ? 0 : 1;

  bool get portAIsBidirectional => groupAMode == 2;
  bool get portAIsInput => groupAMode == 2 ? false : ((controlWord >> 4) & 1) == 1;
  bool get portCUpperIsInput => ((controlWord >> 3) & 1) == 1;
  bool get portBIsInput => ((controlWord >> 1) & 1) == 1;
  bool get portCLowerIsInput => (controlWord & 1) == 1;

  String get portADirectionLabel =>
      portAIsBidirectional ? 'BI-DIR' : (portAIsInput ? 'IN' : 'OUT');
  String get portCDirectionLabel =>
      'PCU:${portCUpperIsInput ? "IN" : "OUT"}/PCL:${portCLowerIsInput ? "IN" : "OUT"}';

  String get groupAModeLabel => switch (groupAMode) {
        0 => 'Mode 0 (Basic I/O)',
        1 => 'Mode 1 (Strobed I/O)',
        _ => 'Mode 2 (Bidirectional)',
      };

  String get groupBModeLabel =>
      groupBMode == 0 ? 'Mode 0 (Basic I/O)' : 'Mode 1 (Strobed I/O)';

  @override
  List<Object?> get props => [
        controlWord,
        portA,
        portB,
        portC,
        lastOperation,
        warning,
      ];
}

class I8255BusRow {
  const I8255BusRow({
    required this.a1,
    required this.a0,
    required this.csLow,
    required this.rdLow,
    required this.wrLow,
    required this.action,
  });

  final int a1, a0;
  final bool csLow, rdLow, wrLow;
  final String action;
}

/// Pure-Dart Intel 8255A datasheet engine.
class I8255Engine {
  const I8255Engine._();

  static const List<I8255BusRow> busTable = [
    I8255BusRow(a1: 0, a0: 0, csLow: true, rdLow: true, wrLow: false, action: 'Read Port A → D0–D7'),
    I8255BusRow(a1: 0, a0: 1, csLow: true, rdLow: true, wrLow: false, action: 'Read Port B → D0–D7'),
    I8255BusRow(a1: 1, a0: 0, csLow: true, rdLow: true, wrLow: false, action: 'Read Port C → D0–D7'),
    I8255BusRow(a1: 0, a0: 0, csLow: true, rdLow: false, wrLow: true, action: 'Write D0–D7 → Port A'),
    I8255BusRow(a1: 0, a0: 1, csLow: true, rdLow: false, wrLow: true, action: 'Write D0–D7 → Port B'),
    I8255BusRow(a1: 1, a0: 0, csLow: true, rdLow: false, wrLow: true, action: 'Write D0–D7 → Port C'),
    I8255BusRow(a1: 1, a0: 1, csLow: true, rdLow: false, wrLow: true, action: 'Write Control Word (I/O or BSR)'),
    I8255BusRow(a1: 1, a0: 1, csLow: true, rdLow: true, wrLow: false, action: 'Illegal Condition (Control Reg is write-only)'),
    I8255BusRow(a1: 0, a0: 0, csLow: false, rdLow: false, wrLow: false, action: 'Data Bus Tri-State (Deselected)'),
  ];

  static String _h2(int v) =>
      '${(v & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0')}H';

  /// Builds an I/O Mode (`D7 = 1`) control word.
  static int buildIoControlWord({
    required int groupAMode, // 0, 1, or 2
    required bool portAInput,
    required bool portCUpperInput,
    required int groupBMode, // 0 or 1
    required bool portBInput,
    required bool portCLowerInput,
  }) {
    final gA = groupAMode.clamp(0, 2);
    final gB = groupBMode.clamp(0, 1);
    return 0x80 |
        (gA << 5) |
        (portAInput ? 0x10 : 0) |
        (portCUpperInput ? 0x08 : 0) |
        (gB << 2) |
        (portBInput ? 0x02 : 0) |
        (portCLowerInput ? 0x01 : 0);
  }

  /// Builds a BSR (`D7 = 0`) control word to set/reset a single Port C bit (`0..7`).
  static int buildBsrControlWord({required int bit, required bool setHigh}) {
    final b = bit.clamp(0, 7);
    return (b << 1) | (setHigh ? 1 : 0);
  }

  /// Writes a byte to the 8255A Control Register (`A1=1, A0=1, CS#=0, WR#=0`).
  static I8255State writeControlWord(I8255State state, int rawByte) {
    final byte = rawByte & 0xFF;
    if ((byte & 0x80) == 0) {
      // BSR Mode: modifies single Port C bit without changing I/O mode word!
      final bit = (byte >> 1) & 0x07;
      final setHigh = (byte & 0x01) == 1;
      final newPortC = setHigh
          ? (state.portC | (1 << bit))
          : (state.portC & ~(1 << bit));
      final isUpper = bit >= 4;
      final isInput = isUpper ? state.portCUpperIsInput : state.portCLowerIsInput;
      final warn = isInput
          ? 'PC$bit is configured as INPUT — BSR latches the output flip-flop, but pin remains high-Z until set to Output.'
          : null;
      return I8255State(
        controlWord: state.controlWord,
        portA: state.portA,
        portB: state.portB,
        portC: newPortC & 0xFF,
        lastOperation: 'BSR (${_h2(byte)}): PC$bit ← ${setHigh ? 1 : 0}',
        warning: warn,
      );
    }

    // I/O Mode Set clears output latches to 00H per Intel 8255A datasheet.
    return I8255State(
      controlWord: byte,
      portA: 0x00,
      portB: 0x00,
      portC: 0x00,
      lastOperation: 'I/O Mode Set (${_h2(byte)}) — latches cleared to 00H',
      warning: ((byte >> 5) & 3) == 2
          ? 'Mode 2 uses PC3–PC7 for bidirectional handshaking (OBF#, ACK#, INTR, STB#, IBF).'
          : null,
    );
  }

  /// Writes data to Port A/B/C (`0=PA, 1=PB, 2=PC`).
  static I8255State writePort(I8255State state, int portIndex, int rawByte) {
    final v = rawByte & 0xFF;
    switch (portIndex) {
      case 0:
        return I8255State(
          controlWord: state.controlWord,
          portA: v,
          portB: state.portB,
          portC: state.portC,
          lastOperation: 'OUT PA ← ${_h2(v)}',
          warning: state.portAIsBidirectional
              ? 'Mode 2: Port A is bidirectional — writes output via OBFA#/ACKA# handshaking.'
              : (state.portAIsInput
                  ? 'Port A is INPUT — written byte sits in latch until PA is set to Output.'
                  : null),
        );
      case 1:
        return I8255State(
          controlWord: state.controlWord,
          portA: state.portA,
          portB: v,
          portC: state.portC,
          lastOperation: 'OUT PB ← ${_h2(v)}',
          warning: state.portBIsInput
              ? 'Port B is INPUT — written byte sits in latch until PB is set to Output.'
              : null,
        );
      default:
        return I8255State(
          controlWord: state.controlWord,
          portA: state.portA,
          portB: state.portB,
          portC: v,
          lastOperation: 'OUT PC ← ${_h2(v)}',
          warning: (state.portCUpperIsInput || state.portCLowerIsInput)
              ? 'Part of Port C is INPUT — output only drives bits configured as Output.'
              : null,
        );
    }
  }

  /// Illegal read from Control Register (`A1=1, A0=1, RD#=0`).
  static I8255State readControlRegisterWarning(I8255State state) => I8255State(
        controlWord: state.controlWord,
        portA: state.portA,
        portB: state.portB,
        portC: state.portC,
        lastOperation: 'Illegal read on A1=1, A0=1 (Control Register)',
        warning: '8255A Control Register is WRITE-ONLY! Reading it puts D0–D7 in high-Z / illegal state.',
      );
}
