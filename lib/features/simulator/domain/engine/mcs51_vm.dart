import '../models/ic80xx_models.dart';
import '../models/virtual_bench_models.dart';
import 'mcs51_assembler.dart';
import 'mcs51_disassembler.dart';
import 'mcs51_intel_hex.dart';

class _VmSnapshot {
  _VmSnapshot({
    required this.iram,
    required this.sfr,
    required this.xram,
    required this.serialTxLen,
    required this.pc,
    required this.totalCycles,
    required this.executedInstructions,
    required this.lastPswChangedMask,
    required this.halted,
    required this.lastTrace,
    required this.lastDelta,
    required this.stepper,
  });

  final List<int> iram;
  final List<int> sfr;
  final Map<int, int> xram;
  final int serialTxLen;
  final int pc;
  final int totalCycles;
  final int executedInstructions;
  final int lastPswChangedMask;
  final bool halted;
  final String? lastTrace;
  final String? lastDelta;
  final StepperMotorState stepper;
}

/// Deterministic pure-Dart MCS-51 virtual machine with Step Back (undo ring buffer),
/// Step Over, plain-English delta traces, Intel HEX loading, coupled Timer/Interrupt
/// ticking, breakpoints, step-budget watchdog, and virtual bench peripherals.
class Mcs51Vm {
  Mcs51Vm({
    this.variant = Mcs51Variant.ic8051,
    this.crystalHz = 11059200,
    this.ledActiveLow = true,
    this.port0HasPullUp = true,
    this.maxUndoSteps = 200,
  }) {
    reset();
  }

  Mcs51Variant variant;
  double crystalHz;
  bool ledActiveLow;
  bool port0HasPullUp;
  final int maxUndoSteps;

  final List<int> iram = List.filled(256, 0);
  final List<int> sfr = List.filled(128, 0);
  final Map<int, int> xram = {};
  final List<int> serialTxLog = [];
  final List<int> serialRxQueue = [];
  final List<_VmSnapshot> _history = [];

  final Hd44780Lcd lcd = Hd44780Lcd();
  StepperMotorState stepper = const StepperMotorState(
    angleDeg: 0,
    activeCoils: 0,
    stepCount: 0,
    faultMessage: null,
  );
  (int row, int col)? pressedKeypadKey;
  final List<int> portInputMasks = [0xFF, 0xFF, 0xFF, 0xFF];

  int pc = 0;
  int totalCycles = 0;
  int executedInstructions = 0;
  int lastPswChangedMask = 0;
  bool halted = false;
  bool watchdogTripped = false;
  String? lastError;
  String? lastTrace;
  String? lastDelta;
  final Set<int> breakpoints = {};
  final List<HardwareWarning> warnings = [];

  AssemblyProgram _program = const AssemblyProgram(
    instructions: [],
    labels: {},
    equates: {},
    dataTable: {},
    errors: [],
  );
  Map<int, ParsedInstruction> _addrToInstr = {};

  AssemblyProgram get program => _program;
  bool get canStepBack => _history.isNotEmpty;
  int get historyDepth => _history.length;

  double get machineCycleUs => 12.0 / crystalHz * 1e6;
  double get elapsedUs => totalCycles * machineCycleUs;

  int get acc => readSfr(Mcs51Sfr.acc);
  set acc(int v) => writeSfr(Mcs51Sfr.acc, v);

  int get b => readSfr(Mcs51Sfr.b);
  set b(int v) => writeSfr(Mcs51Sfr.b, v);

  int get psw => readSfr(Mcs51Sfr.psw);
  set psw(int v) {
    final old = readSfr(Mcs51Sfr.psw);
    final nv = v & 0xFF;
    writeSfr(Mcs51Sfr.psw, nv);
    lastPswChangedMask = old ^ nv;
    _updateParity();
  }

  int get sp => readSfr(Mcs51Sfr.sp);
  set sp(int v) => writeSfr(Mcs51Sfr.sp, v);

  int get dptr => (readSfr(Mcs51Sfr.dph) << 8) | readSfr(Mcs51Sfr.dpl);
  set dptr(int v) {
    writeSfr(Mcs51Sfr.dph, (v >> 8) & 0xFF);
    writeSfr(Mcs51Sfr.dpl, v & 0xFF);
  }

  bool get carry => (readSfr(Mcs51Sfr.psw) & 0x80) != 0;
  set carry(bool v) => _setPswBit(7, v);

  bool get auxCarry => (readSfr(Mcs51Sfr.psw) & 0x40) != 0;
  set auxCarry(bool v) => _setPswBit(6, v);

  bool get overflow => (readSfr(Mcs51Sfr.psw) & 0x04) != 0;
  set overflow(bool v) => _setPswBit(2, v);

  int get registerBank => (readSfr(Mcs51Sfr.psw) >> 3) & 0x03;

  int getPort(int port) {
    final latch = switch (port) {
      0 => readSfr(Mcs51Sfr.p0),
      1 => readSfr(Mcs51Sfr.p1),
      2 => readSfr(Mcs51Sfr.p2),
      3 => readSfr(Mcs51Sfr.p3),
      _ => 0xFF,
    };
    var val = latch & portInputMasks[port.clamp(0, 3)];
    if (port == 2) {
      val = Keypad4x4.applyKeyToPort(
        portLatch: val,
        pressedKey: pressedKeypadKey,
      );
    }
    return val;
  }

  ParsedInstruction? get currentInstruction => _addrToInstr[pc];

  String exportIntelHex() => Mcs51IntelHex.encode(_program.dataTable);

  void reset() {
    iram.fillRange(0, iram.length, 0);
    sfr.fillRange(0, sfr.length, 0);
    xram.clear();
    serialTxLog.clear();
    _history.clear();
    warnings.clear();
    lcd.reset();
    stepper = const StepperMotorState(
      angleDeg: 0,
      activeCoils: 0,
      stepCount: 0,
      faultMessage: null,
    );
    writeSfr(Mcs51Sfr.sp, 0x07);
    writeSfr(Mcs51Sfr.p0, 0xFF);
    writeSfr(Mcs51Sfr.p1, 0xFF);
    writeSfr(Mcs51Sfr.p2, 0xFF);
    writeSfr(Mcs51Sfr.p3, 0xFF);
    pc = _program.instructions.isNotEmpty
        ? _program.instructions.first.address
        : 0;
    totalCycles = 0;
    executedInstructions = 0;
    lastPswChangedMask = 0;
    halted = false;
    watchdogTripped = false;
    lastError = null;
    lastTrace = 'Reset complete (SP=07H, P0–P3=FFH)';
    lastDelta = null;
    _refreshHardwareWarnings();
  }

  AssemblyProgram loadSource(String source) {
    _program = Mcs51Assembler.assemble(source);
    _addrToInstr = {for (final ins in _program.instructions) ins.address: ins};
    reset();
    return _program;
  }

  /// Parses Intel HEX, disassembles into instructions, and loads into ROM.
  IntelHexParseResult loadIntelHex(String hexSource) {
    final parsed = Mcs51IntelHex.decode(hexSource);
    if (!parsed.isValid) return parsed;
    final dis = Mcs51Disassembler.disassemble(parsed.memory);
    final insList = <ParsedInstruction>[];
    for (var i = 0; i < dis.length; i++) {
      final line = dis[i];
      final parts = line.mnemonic.split(RegExp(r'\s+'));
      final op = parts.first.toUpperCase();
      final rest = parts.length > 1 ? parts.sublist(1).join(' ') : '';
      final ops = rest.isEmpty
          ? const <String>[]
          : rest.split(',').map((s) => s.trim()).toList();
      insList.add(
        ParsedInstruction(
          lineNumber: i + 1,
          address: line.address,
          rawText: line.mnemonic,
          mnemonic: op,
          operands: ops,
          bytes: line.bytes.length,
          machineCycles: (op == 'MUL' || op == 'DIV') ? 4 : (line.bytes.length >= 3 ? 2 : 1),
        ),
      );
    }
    _program = AssemblyProgram(
      instructions: insList,
      labels: const {},
      equates: const {},
      dataTable: Map<int, int>.from(parsed.memory),
      errors: const [],
    );
    _addrToInstr = {for (final ins in insList) ins.address: ins};
    reset();
    lastTrace = 'Loaded Intel HEX (${parsed.memory.length} bytes, ${parsed.recordCount} records)';
    return parsed;
  }

  int readSfr(int addr) {
    if (addr < 0x80 || addr > 0xFF) return 0;
    return sfr[addr - 0x80];
  }

  void writeSfr(int addr, int value) {
    if (addr < 0x80 || addr > 0xFF) return;
    final byte = value & 0xFF;
    sfr[addr - 0x80] = byte;
    if (addr == Mcs51Sfr.acc) _updateParity();
    if (addr == Mcs51Sfr.sbuf) {
      serialTxLog.add(byte);
      sfr[Mcs51Sfr.scon - 0x80] |= 0x02; // Set TI flag
    }
    if (addr == Mcs51Sfr.p2) {
      stepper = StepperMotorState.update(stepper, byte);
    }
    // Feed HD44780 LCD when P3 control lines (`RS=P3.5, RW=P3.6, EN=P3.7`) toggle with P1 data bus
    if (addr == Mcs51Sfr.p3 || addr == Mcs51Sfr.p1) {
      final p3 = readSfr(Mcs51Sfr.p3);
      lcd.updatePins(
        rs: (p3 >> 5) & 1,
        rw: (p3 >> 6) & 1,
        en: (p3 >> 7) & 1,
        data: readSfr(Mcs51Sfr.p1),
      );
    }
  }

  void _pushSnapshot() {
    if (_history.length >= maxUndoSteps) {
      _history.removeAt(0);
    }
    _history.add(
      _VmSnapshot(
        iram: List<int>.from(iram),
        sfr: List<int>.from(sfr),
        xram: Map<int, int>.from(xram),
        serialTxLen: serialTxLog.length,
        pc: pc,
        totalCycles: totalCycles,
        executedInstructions: executedInstructions,
        lastPswChangedMask: lastPswChangedMask,
        halted: halted,
        lastTrace: lastTrace,
        lastDelta: lastDelta,
        stepper: stepper,
      ),
    );
  }

  /// Rewinds the VM by one instruction cleanly using the snapshot ring buffer.
  bool stepBack() {
    if (_history.isEmpty) return false;
    final snap = _history.removeLast();
    for (var i = 0; i < 256; i++) {
      iram[i] = snap.iram[i];
    }
    for (var i = 0; i < 128; i++) {
      sfr[i] = snap.sfr[i];
    }
    xram
      ..clear()
      ..addAll(snap.xram);
    if (serialTxLog.length > snap.serialTxLen) {
      serialTxLog.removeRange(snap.serialTxLen, serialTxLog.length);
    }
    pc = snap.pc;
    totalCycles = snap.totalCycles;
    executedInstructions = snap.executedInstructions;
    lastPswChangedMask = snap.lastPswChangedMask;
    halted = snap.halted;
    watchdogTripped = false;
    lastTrace = '↶ Undid step → PC=${_hex4(pc)}H';
    lastDelta = snap.lastDelta;
    stepper = snap.stepper;
    _refreshHardwareWarnings();
    return true;
  }

  /// Steps over `LCALL`/`ACALL` until execution returns to `nextPc` (or watchdog limit).
  int stepOver({int maxSteps = 500}) {
    final ins = _addrToInstr[pc];
    if (ins == null) return 0;
    if (ins.mnemonic != 'LCALL' && ins.mnemonic != 'ACALL') {
      return step() ? 1 : 0;
    }
    final returnPc = ins.address + ins.bytes;
    var steps = 0;
    while (steps < maxSteps && !halted) {
      if (!step()) break;
      steps++;
      if (pc == returnPc) break;
    }
    return steps;
  }

  int run({int maxSteps = 2000}) {
    var steps = 0;
    while (steps < maxSteps && !halted) {
      if (steps > 0 && breakpoints.contains(currentInstruction?.lineNumber)) {
        lastTrace = 'Paused at breakpoint line ${currentInstruction?.lineNumber}';
        break;
      }
      if (!step()) break;
      steps++;
    }
    if (steps >= maxSteps && !halted) {
      watchdogTripped = true;
      warnings.add(
        HardwareWarning(
          code: 'WATCHDOG',
          message:
              'Step budget ($maxSteps instructions) reached — paused to prevent UI freeze.',
        ),
      );
    }
    return steps;
  }

  bool step() {
    if (halted) return false;
    final ins = _addrToInstr[pc];
    if (ins == null) {
      halted = true;
      lastTrace = 'End of program at PC=${_hex4(pc)}H';
      return false;
    }

    _pushSnapshot();
    final prevAcc = acc;
    final prevB = b;
    final prevSp = sp;
    final prevP1 = readSfr(Mcs51Sfr.p1);
    final prevPsw = readSfr(Mcs51Sfr.psw);
    final nextPc = ins.address + ins.bytes;
    var targetPc = nextPc;
    lastError = null;
    watchdogTripped = false;

    try {
      final ops = ins.operands;
      switch (ins.mnemonic) {
        case 'NOP':
          break;
        case 'MOV':
          _execMov(ops[0], ops[1]);
        case 'MOVC':
          final base = ops[1].toUpperCase().contains('DPTR') ? dptr : nextPc;
          acc = _program.dataTable[(base + acc) & 0xFFFF] ?? 0;
        case 'MOVX':
          if (ops[0].toUpperCase() == 'A') {
            acc = xram[_resolveMovxAddr(ops[1])] ?? 0;
          } else {
            xram[_resolveMovxAddr(ops[0])] = acc;
          }
        case 'PUSH':
          final v = _readDirect(_resolveDirectAddr(ops[0]));
          final newSp = (sp + 1) & 0xFF;
          sp = newSp;
          iram[newSp] = v;
        case 'POP':
          final curSp = sp;
          _writeDirect(_resolveDirectAddr(ops[0]), iram[curSp]);
          sp = (curSp - 1) & 0xFF;
        case 'XCH':
          final a = acc;
          final bVal = _readOperand(ops[1]);
          acc = bVal;
          _writeOperand(ops[1], a);
        case 'ADD':
          _execAdd(_readOperand(ops[1]), withCarry: false);
        case 'ADDC':
          _execAdd(_readOperand(ops[1]), withCarry: true);
        case 'SUBB':
          _execSubb(_readOperand(ops[1]));
        case 'INC':
          if (ops[0].toUpperCase() == 'DPTR') {
            dptr = (dptr + 1) & 0xFFFF;
          } else {
            _writeOperand(ops[0], (_readOperand(ops[0]) + 1) & 0xFF);
          }
        case 'DEC':
          _writeOperand(ops[0], (_readOperand(ops[0]) - 1) & 0xFF);
        case 'MUL':
          final prod = acc * b;
          acc = prod & 0xFF;
          b = (prod >> 8) & 0xFF;
          carry = false;
          overflow = prod > 255;
        case 'DIV':
          if (b == 0) {
            overflow = true;
            carry = false;
          } else {
            final q = acc ~/ b;
            final r = acc % b;
            acc = q;
            b = r;
            overflow = false;
            carry = false;
          }
        case 'DA':
          _execDa();
        case 'ANL':
          if (ops[0].toUpperCase() == 'C') {
            carry = carry && _readBitOperand(ops[1]);
          } else {
            _writeOperand(ops[0], _readOperand(ops[0]) & _readOperand(ops[1]));
          }
        case 'ORL':
          if (ops[0].toUpperCase() == 'C') {
            carry = carry || _readBitOperand(ops[1]);
          } else {
            _writeOperand(ops[0], _readOperand(ops[0]) | _readOperand(ops[1]));
          }
        case 'XRL':
          _writeOperand(ops[0], _readOperand(ops[0]) ^ _readOperand(ops[1]));
        case 'CLR':
          if (ops[0].toUpperCase() == 'A') {
            acc = 0;
          } else {
            _writeBit(ops[0], false);
          }
        case 'SETB':
          _writeBit(ops[0], true);
        case 'CPL':
          if (ops[0].toUpperCase() == 'A') {
            acc = (~acc) & 0xFF;
          } else {
            _writeBit(ops[0], !_readBit(ops[0]));
          }
        case 'RL':
          acc = ((acc << 1) | ((acc >> 7) & 1)) & 0xFF;
        case 'RR':
          acc = ((acc >> 1) | ((acc & 1) << 7)) & 0xFF;
        case 'RLC':
          final oldC = carry ? 1 : 0;
          carry = (acc & 0x80) != 0;
          acc = ((acc << 1) | oldC) & 0xFF;
        case 'RRC':
          final oldC = carry ? 1 : 0;
          carry = (acc & 0x01) != 0;
          acc = ((acc >> 1) | (oldC << 7)) & 0xFF;
        case 'SWAP':
          acc = ((acc & 0x0F) << 4) | ((acc & 0xF0) >> 4);
        case 'SJMP':
        case 'LJMP':
        case 'AJMP':
          if (ops[0].trim() == r'$') {
            halted = true;
            targetPc = ins.address;
          } else {
            targetPc = _resolveTarget(ops[0]);
          }
        case 'JMP':
          targetPc = (dptr + acc) & 0xFFFF;
        case 'JZ':
          if (acc == 0) targetPc = _resolveTarget(ops[0]);
        case 'JNZ':
          if (acc != 0) targetPc = _resolveTarget(ops[0]);
        case 'JC':
          if (carry) targetPc = _resolveTarget(ops[0]);
        case 'JNC':
          if (!carry) targetPc = _resolveTarget(ops[0]);
        case 'JB':
          if (_readBit(ops[0])) targetPc = _resolveTarget(ops[1]);
        case 'JNB':
          if (!_readBit(ops[0])) targetPc = _resolveTarget(ops[1]);
        case 'JBC':
          if (_readBit(ops[0])) {
            _writeBit(ops[0], false);
            targetPc = _resolveTarget(ops[1]);
          }
        case 'CJNE':
          final lhs = _readOperand(ops[0]);
          final rhs = _readOperand(ops[1]);
          carry = lhs < rhs;
          if (lhs != rhs) targetPc = _resolveTarget(ops[2]);
        case 'DJNZ':
          final nextVal = (_readOperand(ops[0]) - 1) & 0xFF;
          _writeOperand(ops[0], nextVal);
          if (nextVal != 0) targetPc = _resolveTarget(ops[1]);
        case 'ACALL':
        case 'LCALL':
          final sp1 = (sp + 1) & 0xFF;
          iram[sp1] = nextPc & 0xFF;
          final sp2 = (sp1 + 1) & 0xFF;
          iram[sp2] = (nextPc >> 8) & 0xFF;
          sp = sp2;
          targetPc = _resolveTarget(ops[0]);
        case 'RET':
        case 'RETI':
          final hi = iram[sp];
          final lo = iram[(sp - 1) & 0xFF];
          sp = (sp - 2) & 0xFF;
          targetPc = (hi << 8) | lo;
      }
    } catch (e) {
      lastError = 'Line ${ins.lineNumber}: $e';
      halted = true;
      return false;
    }

    _updateParity();
    final newPsw = readSfr(Mcs51Sfr.psw);
    lastPswChangedMask = prevPsw ^ newPsw;
    pc = targetPc;
    totalCycles += ins.machineCycles;
    executedInstructions += 1;

    // Couple internal Timer 0/1 ticking into the VM machine-cycle clock
    _tickHardwareTimers(ins.machineCycles);

    // Build plain-English delta trace
    final deltas = <String>[];
    if (acc != prevAcc) deltas.add('ACC: ${_hex2(prevAcc)}→${_hex2(acc)}');
    if (b != prevB) deltas.add('B: ${_hex2(prevB)}→${_hex2(b)}');
    if (sp != prevSp) deltas.add('SP: ${_hex2(prevSp)}→${_hex2(sp)}');
    if (readSfr(Mcs51Sfr.p1) != prevP1) {
      deltas.add('P1: ${_hex2(prevP1)}→${_hex2(readSfr(Mcs51Sfr.p1))}');
    }
    if (lastPswChangedMask != 0) {
      if ((lastPswChangedMask & 0x80) != 0) deltas.add('CY→${carry ? 1 : 0}');
      if ((lastPswChangedMask & 0x04) != 0) deltas.add('OV→${overflow ? 1 : 0}');
    }
    lastDelta = deltas.isEmpty ? 'No register deltas' : deltas.join(' · ');
    lastTrace = 'L${ins.lineNumber}: ${ins.rawText}  (+${ins.machineCycles} MC)';
    _refreshHardwareWarnings();
    return true;
  }

  void _tickHardwareTimers(int cycles) {
    final tcon = readSfr(Mcs51Sfr.tcon);
    final tmod = readSfr(Mcs51Sfr.tmod);
    final ie = readSfr(Mcs51Sfr.ie);

    // Timer 0 (TR0 = TCON.4, C/T0# = TMOD.2, Mode = TMOD.1:0)
    if ((tcon & 0x10) != 0 && (tmod & 0x04) == 0) {
      final mode = tmod & 0x03;
      var tl = readSfr(Mcs51Sfr.tl0);
      var th = readSfr(Mcs51Sfr.th0);
      var overflowed = false;
      for (var i = 0; i < cycles; i++) {
        if (mode == 2) {
          tl++;
          if (tl >= 256) {
            tl = th;
            overflowed = true;
          }
        } else {
          var v = (th << 8) | tl;
          v++;
          final max = mode == 0 ? 8192 : 65536;
          if (v >= max) {
            v = 0;
            overflowed = true;
          }
          th = (v >> 8) & 0xFF;
          tl = v & 0xFF;
        }
      }
      sfr[Mcs51Sfr.th0 - 0x80] = th;
      sfr[Mcs51Sfr.tl0 - 0x80] = tl;
      if (overflowed) {
        sfr[Mcs51Sfr.tcon - 0x80] |= 0x20; // Set TF0
        if ((ie & 0x82) == 0x82 && _addrToInstr.containsKey(0x000B)) {
          final sp1 = (sp + 1) & 0xFF;
          iram[sp1] = pc & 0xFF;
          final sp2 = (sp1 + 1) & 0xFF;
          iram[sp2] = (pc >> 8) & 0xFF;
          sp = sp2;
          pc = 0x000B;
        }
      }
    }
  }

  void _updateParity() {
    var count = 0;
    var v = readSfr(Mcs51Sfr.acc);
    while (v != 0) {
      count += v & 1;
      v >>= 1;
    }
    const pswIdx = Mcs51Sfr.psw - 0x80;
    if (count.isOdd) {
      sfr[pswIdx] |= 0x01;
    } else {
      sfr[pswIdx] &= ~0x01;
    }
  }

  void _setPswBit(int bit, bool on) {
    const pswIdx = Mcs51Sfr.psw - 0x80;
    if (on) {
      sfr[pswIdx] |= (1 << bit);
    } else {
      sfr[pswIdx] &= ~(1 << bit);
    }
  }

  void _execMov(String dst, String src) {
    final dUp = dst.trim().toUpperCase();
    final sUp = src.trim().toUpperCase();
    if (dUp == 'C') {
      carry = _readBit(src);
      return;
    }
    if (sUp == 'C') {
      _writeBit(dst, carry);
      return;
    }
    if (dUp == 'DPTR') {
      dptr = _readImmediateOrSym(src);
      return;
    }
    _writeOperand(dst, _readOperand(src));
  }

  void _execAdd(int rhs, {required bool withCarry}) {
    final a = acc;
    final cIn = withCarry && carry ? 1 : 0;
    final sum = a + rhs + cIn;
    auxCarry = ((a & 0x0F) + (rhs & 0x0F) + cIn) > 0x0F;
    carry = sum > 0xFF;
    final res = sum & 0xFF;
    overflow = (((a ^ res) & (rhs ^ res)) & 0x80) != 0;
    acc = res;
  }

  void _execSubb(int rhs) {
    final a = acc;
    final borrow = carry ? 1 : 0;
    final diff = a - rhs - borrow;
    auxCarry = (a & 0x0F) < ((rhs & 0x0F) + borrow);
    carry = diff < 0;
    final res = diff & 0xFF;
    overflow = (((a ^ rhs) & (a ^ res)) & 0x80) != 0;
    acc = res;
  }

  void _execDa() {
    var a = acc;
    var c = carry;
    if ((a & 0x0F) > 9 || auxCarry) {
      a += 0x06;
      if (a > 0xFF) c = true;
    }
    a &= 0xFF;
    if (((a >> 4) & 0x0F) > 9 || c) {
      a += 0x60;
      if (a > 0xFF) c = true;
    }
    acc = a & 0xFF;
    carry = c;
  }

  int _resolveMovxAddr(String op) {
    final up = op.trim().toUpperCase();
    if (up == '@DPTR') return dptr;
    if (up == '@R0') return (getPort(2) << 8) | _readReg(0);
    if (up == '@R1') return (getPort(2) << 8) | _readReg(1);
    return 0;
  }

  int _readReg(int r) => iram[registerBank * 8 + r];
  void _writeReg(int r, int v) => iram[registerBank * 8 + r] = v & 0xFF;

  int _resolveDirectAddr(String op) {
    final up = op.trim().toUpperCase();
    if (Mcs51Sfr.byName.containsKey(up)) return Mcs51Sfr.byName[up]!;
    if (_program.equates.containsKey(up)) return _program.equates[up]!;
    final num = Mcs51Assembler.parseNumber(up, _program.equates);
    if (num != null) return num & 0xFF;
    throw StateError('Unknown direct address: $op');
  }

  int _readDirect(int addr) {
    if (addr >= 0x80) return readSfr(addr);
    return iram[addr & 0x7F];
  }

  void _writeDirect(int addr, int value) {
    if (addr >= 0x80) {
      writeSfr(addr, value);
    } else {
      iram[addr & 0x7F] = value & 0xFF;
    }
  }

  int _readImmediateOrSym(String op) {
    final s = op.trim();
    final raw = s.startsWith('#') ? s.substring(1) : s;
    final up = raw.toUpperCase();
    if (_program.labels.containsKey(up)) return _program.labels[up]!;
    final v = Mcs51Assembler.parseNumber(raw, _program.equates);
    if (v != null) return v;
    throw StateError('Invalid immediate: $op');
  }

  int _readOperand(String op) {
    final s = op.trim();
    final up = s.toUpperCase();
    if (s.startsWith('#')) return _readImmediateOrSym(s) & 0xFF;
    if (up == 'A' || up == 'ACC') return acc;
    if (up == 'B') return b;
    if (RegExp(r'^R[0-7]$').hasMatch(up)) {
      return _readReg(int.parse(up.substring(1)));
    }
    if (up == '@R0') return iram[_readReg(0) & 0xFF];
    if (up == '@R1') return iram[_readReg(1) & 0xFF];
    final addr = _resolveDirectAddr(s);
    if (addr == Mcs51Sfr.sbuf && serialRxQueue.isNotEmpty) {
      return serialRxQueue.removeAt(0) & 0xFF;
    }
    if (addr == Mcs51Sfr.p0) return getPort(0);
    if (addr == Mcs51Sfr.p1) return getPort(1);
    if (addr == Mcs51Sfr.p2) return getPort(2);
    if (addr == Mcs51Sfr.p3) return getPort(3);
    return _readDirect(addr);
  }

  void _writeOperand(String op, int value) {
    final v = value & 0xFF;
    final s = op.trim();
    final up = s.toUpperCase();
    if (up == 'A' || up == 'ACC') {
      acc = v;
      return;
    }
    if (up == 'B') {
      b = v;
      return;
    }
    if (RegExp(r'^R[0-7]$').hasMatch(up)) {
      _writeReg(int.parse(up.substring(1)), v);
      return;
    }
    if (up == '@R0') {
      iram[_readReg(0) & 0xFF] = v;
      return;
    }
    if (up == '@R1') {
      iram[_readReg(1) & 0xFF] = v;
      return;
    }
    _writeDirect(_resolveDirectAddr(s), v);
  }

  bool _readBitOperand(String op) {
    final t = op.trim();
    if (t.startsWith('/')) return !_readBit(t.substring(1));
    return _readBit(t);
  }

  int _resolveBitAddr(String op) {
    final up = op.trim().toUpperCase();
    if (Mcs51Sfr.bitByName.containsKey(up)) return Mcs51Sfr.bitByName[up]!;
    final n = Mcs51Assembler.parseNumber(up, _program.equates);
    if (n != null) return n & 0xFF;
    throw StateError('Unknown bit address: $op');
  }

  bool _readBit(String op) {
    final addr = _resolveBitAddr(op);
    if (addr < 0x80) {
      final byteAddr = 0x20 + (addr >> 3);
      return ((iram[byteAddr] >> (addr & 7)) & 1) == 1;
    }
    final sfrAddr = addr & 0xF8;
    return ((readSfr(sfrAddr) >> (addr & 7)) & 1) == 1;
  }

  void _writeBit(String op, bool on) {
    final addr = _resolveBitAddr(op);
    final mask = 1 << (addr & 7);
    if (addr < 0x80) {
      final byteAddr = 0x20 + (addr >> 3);
      iram[byteAddr] = on ? (iram[byteAddr] | mask) : (iram[byteAddr] & ~mask);
    } else {
      final sfrAddr = addr & 0xF8;
      final cur = readSfr(sfrAddr);
      writeSfr(sfrAddr, on ? (cur | mask) : (cur & ~mask));
    }
  }

  int _resolveTarget(String op) {
    final up = op.trim().toUpperCase();
    if (_program.labels.containsKey(up)) return _program.labels[up]!;
    final n = Mcs51Assembler.parseNumber(up, _program.equates);
    if (n != null) return n & 0xFFFF;
    throw StateError('Unknown branch target: $op');
  }

  void _refreshHardwareWarnings() {
    warnings.clear();
    if (!port0HasPullUp) {
      warnings.add(
        const HardwareWarning(
          code: 'P0_PULLUP',
          isFault: true,
          message:
              'Port 0 is open-drain! Without external 10 kΩ pull-ups, logic HIGH pins float (Hi-Z).',
        ),
      );
    }
    if (!ledActiveLow) {
      warnings.add(
        const HardwareWarning(
          code: 'LED_SOURCE',
          message:
              'Active-HIGH LED sourcing: classic 8051 quasi-bidirectional ports source very weak current. Wire LEDs active-LOW for full brightness.',
        ),
      );
    }
    if (sp >= 0x20 && sp <= 0x2F) {
      warnings.add(
        HardwareWarning(
          code: 'STACK_BITRAM',
          isFault: true,
          message:
              'Stack pointer SP=0x${_hex2(sp)} is colliding with bit-addressable RAM (20H–2FH)!',
        ),
      );
    } else if (sp > 0x7F && variant != Mcs51Variant.ic8052) {
      warnings.add(
        HardwareWarning(
          code: 'STACK_OVERFLOW',
          isFault: true,
          message:
              'Stack overflow: SP=0x${_hex2(sp)} exceeded 128-byte IRAM limit (7FH) on ${variant.label}.',
        ),
      );
    }
    if (!variant.hasInternalRom) {
      warnings.add(
        const HardwareWarning(
          code: 'ROMLESS_EA',
          message:
              '8031 has no internal ROM — tie EA# (Pin 31) LOW (GND) to boot from external EPROM via PSEN#.',
        ),
      );
    }
    if (stepper.faultMessage != null) {
      warnings.add(
        HardwareWarning(
          code: 'STEPPER_FAULT',
          isFault: true,
          message: stepper.faultMessage!,
        ),
      );
    }
  }

  static String _hex2(int v) =>
      (v & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0');
  static String _hex4(int v) =>
      (v & 0xFFFF).toRadixString(16).toUpperCase().padLeft(4, '0');
}
