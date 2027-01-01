import 'dart:typed_data';
import '../../simulator/domain/engine/mcs51_intel_hex.dart';
import 'i8085_assembler.dart';
import 'i8085_models.dart';

/// Pure-Dart cycle-accurate Intel 8085A VM executing real machine opcodes.
class I8085Vm {
  I8085Vm();

  static const int maxHistory = 200;
  static const int maxRunSteps = 5000;

  // Flag bit masks inside F (S Z 0 AC 0 P 0 CY)
  static const int flagS = 0x80;
  static const int flagZ = 0x40;
  static const int flagAC = 0x10;
  static const int flagP = 0x04;
  static const int flagCY = 0x01;

  int a = 0, b = 0, c = 0, d = 0, e = 0, h = 0, l = 0, f = 0;
  int sp = 0x0000;
  int pc = 0x2000;
  int tStates = 0;
  bool halted = false;

  // Interrupt / Serial I/O control (SIM/RIM)
  bool interruptEnabled = false;
  bool mask75 = true;
  bool mask65 = true;
  bool mask55 = true;
  bool pending75 = false;
  bool pending65 = false;
  bool pending55 = false;
  bool sid = false;
  bool sod = false;

  // Status bus pins for latest machine cycle
  int ioM = 0;
  int s1 = 1;
  int s0 = 1;

  final Uint8List memory = Uint8List(65536);
  final Uint8List ioPorts = Uint8List(256);
  final List<String> warnings = [];
  String lastAction = 'Reset';

  int entryAddress = 0x2000;
  Map<int, int> _loadedProgram = {};
  final List<I8085Snapshot> _history = [];
  bool _lastWasInxDcx = false;

  bool get canStepBack => _history.isNotEmpty;
  int get historyDepth => _history.length;

  bool get signFlag => (f & flagS) != 0;
  bool get zeroFlag => (f & flagZ) != 0;
  bool get auxCarryFlag => (f & flagAC) != 0;
  bool get parityFlag => (f & flagP) != 0;
  bool get carryFlag => (f & flagCY) != 0;

  int get bc => ((b & 0xFF) << 8) | (c & 0xFF);
  int get de => ((d & 0xFF) << 8) | (e & 0xFF);
  int get hl => ((h & 0xFF) << 8) | (l & 0xFF);
  int get psw => ((a & 0xFF) << 8) | (f & 0xFF);

  String get machineCycleLabel {
    if (ioM == 0 && s1 == 1 && s0 == 1) return 'Opcode Fetch';
    if (ioM == 0 && s1 == 1 && s0 == 0) return 'Memory Read';
    if (ioM == 0 && s1 == 0 && s0 == 1) return 'Memory Write';
    if (ioM == 1 && s1 == 1 && s0 == 0) return 'I/O Read';
    if (ioM == 1 && s1 == 0 && s0 == 1) return 'I/O Write';
    if (ioM == 1 && s1 == 1 && s0 == 1) return 'INT Ack';
    if (s1 == 0 && s0 == 0) return 'HALT';
    return 'Idle / Bus';
  }

  static bool _evenParity(int byte) {
    var v = byte & 0xFF;
    var ones = 0;
    while (v != 0) {
      ones += v & 1;
      v >>= 1;
    }
    return (ones & 1) == 0;
  }

  void _updateFlagsSZP(int byte) {
    final v = byte & 0xFF;
    f = (f & ~(flagS | flagZ | flagP));
    if ((v & 0x80) != 0) f |= flagS;
    if (v == 0) f |= flagZ;
    if (_evenParity(v)) f |= flagP;
  }

  void _setBus(int ioMVal, int s1Val, int s0Val) {
    ioM = ioMVal & 1;
    s1 = s1Val & 1;
    s0 = s0Val & 1;
  }

  int _readReg(int code) {
    switch (code & 7) {
      case 0:
        return b;
      case 1:
        return c;
      case 2:
        return d;
      case 3:
        return e;
      case 4:
        return h;
      case 5:
        return l;
      case 6:
        return memory[hl];
      default:
        return a;
    }
  }

  void _writeReg(int code, int value) {
    final v = value & 0xFF;
    switch (code & 7) {
      case 0:
        b = v;
        break;
      case 1:
        c = v;
        break;
      case 2:
        d = v;
        break;
      case 3:
        e = v;
        break;
      case 4:
        h = v;
        break;
      case 5:
        l = v;
        break;
      case 6:
        memory[hl] = v;
        _setBus(0, 0, 1);
        break;
      default:
        a = v;
        break;
    }
  }

  int _readPair(int p) {
    switch (p & 3) {
      case 0:
        return bc;
      case 1:
        return de;
      case 2:
        return hl;
      default:
        return sp;
    }
  }

  void _writePair(int p, int val) {
    final v = val & 0xFFFF;
    switch (p & 3) {
      case 0:
        b = (v >> 8) & 0xFF;
        c = v & 0xFF;
        break;
      case 1:
        d = (v >> 8) & 0xFF;
        e = v & 0xFF;
        break;
      case 2:
        h = (v >> 8) & 0xFF;
        l = v & 0xFF;
        break;
      default:
        sp = v;
        break;
    }
  }

  void loadAssembly(I8085AssemblyResult result) {
    _loadedProgram = Map<int, int>.from(result.memory);
    entryAddress = result.entryAddress;
    reset();
  }

  void reset() {
    a = b = c = d = e = h = l = f = 0;
    sp = 0x0000;
    pc = entryAddress & 0xFFFF;
    tStates = 0;
    halted = false;
    interruptEnabled = false;
    mask75 = mask65 = mask55 = true;
    pending75 = pending65 = pending55 = false;
    sod = false;
    _setBus(0, 1, 1);
    memory.fillRange(0, memory.length, 0);
    ioPorts.fillRange(0, ioPorts.length, 0);
    _loadedProgram.forEach((addr, val) {
      memory[addr & 0xFFFF] = val & 0xFF;
    });
    warnings.clear();
    _history.clear();
    _lastWasInxDcx = false;
    lastAction = 'Reset to ${_h4(pc)}';
  }

  String _h4(int v) =>
      '${(v & 0xFFFF).toRadixString(16).toUpperCase().padLeft(4, '0')}H';

  void _pushSnapshot() {
    if (_history.length >= maxHistory) _history.removeAt(0);
    _history.add(I8085Snapshot(
      a: a,
      b: b,
      c: c,
      d: d,
      e: e,
      h: h,
      l: l,
      f: f,
      sp: sp,
      pc: pc,
      tStates: tStates,
      halted: halted,
      interruptEnabled: interruptEnabled,
      mask75: mask75,
      mask65: mask65,
      mask55: mask55,
      pending75: pending75,
      pending65: pending65,
      pending55: pending55,
      sid: sid,
      sod: sod,
      ioM: ioM,
      s1: s1,
      s0: s0,
      memory: Uint8List.fromList(memory),
      ioPorts: Uint8List.fromList(ioPorts),
      warnings: List<String>.from(warnings),
      lastAction: lastAction,
    ));
  }

  bool stepBack() {
    if (_history.isEmpty) return false;
    final snap = _history.removeLast();
    a = snap.a;
    b = snap.b;
    c = snap.c;
    d = snap.d;
    e = snap.e;
    h = snap.h;
    l = snap.l;
    f = snap.f;
    sp = snap.sp;
    pc = snap.pc;
    tStates = snap.tStates;
    halted = snap.halted;
    interruptEnabled = snap.interruptEnabled;
    mask75 = snap.mask75;
    mask65 = snap.mask65;
    mask55 = snap.mask55;
    pending75 = snap.pending75;
    pending65 = snap.pending65;
    pending55 = snap.pending55;
    sid = snap.sid;
    sod = snap.sod;
    ioM = snap.ioM;
    s1 = snap.s1;
    s0 = snap.s0;
    memory.setAll(0, snap.memory);
    ioPorts.setAll(0, snap.ioPorts);
    warnings
      ..clear()
      ..addAll(snap.warnings);
    lastAction = 'Undo → ${snap.lastAction}';
    return true;
  }

  void _push16(int value) {
    if (sp == 0x0000) {
      warnings.add('SP is 0000H! Initialize SP (e.g., LXI SP, 27FFH) before CALL/PUSH.');
    }
    sp = (sp - 1) & 0xFFFF;
    memory[sp] = (value >> 8) & 0xFF;
    sp = (sp - 1) & 0xFFFF;
    memory[sp] = value & 0xFF;
    _setBus(0, 0, 1);
  }

  int _pop16() {
    final lo = memory[sp];
    sp = (sp + 1) & 0xFFFF;
    final hi = memory[sp];
    sp = (sp + 1) & 0xFFFF;
    _setBus(0, 1, 0);
    return (hi << 8) | lo;
  }

  /// Triggers an external 8085A hardware interrupt following priority order:
  /// `TRAP` (non-maskable) > `RST 7.5` > `RST 6.5` > `RST 5.5`.
  bool triggerInterrupt(String type) {
    _pushSnapshot();
    if (type == I8085InterruptType.trap) {
      _push16(pc);
      interruptEnabled = false;
      pc = I8085InterruptType.vectors[I8085InterruptType.trap]!;
      halted = false;
      tStates += 12;
      _setBus(1, 1, 1);
      lastAction = 'TRAP (NMI) → 0024H';
      return true;
    }
    if (type == I8085InterruptType.rst75) {
      pending75 = true;
      if (interruptEnabled && !mask75) {
        pending75 = false;
        interruptEnabled = false;
        _push16(pc);
        pc = I8085InterruptType.vectors[I8085InterruptType.rst75]!;
        halted = false;
        tStates += 12;
        _setBus(1, 1, 1);
        lastAction = 'RST 7.5 → 003CH';
        return true;
      }
      lastAction = 'RST 7.5 latched (pending)';
      return false;
    }
    if (type == I8085InterruptType.rst65) {
      pending65 = true;
      if (interruptEnabled && !mask65) {
        pending65 = false;
        interruptEnabled = false;
        _push16(pc);
        pc = I8085InterruptType.vectors[I8085InterruptType.rst65]!;
        halted = false;
        tStates += 12;
        _setBus(1, 1, 1);
        lastAction = 'RST 6.5 → 0034H';
        return true;
      }
      lastAction = 'RST 6.5 pending (masked/DI)';
      return false;
    }
    if (type == I8085InterruptType.rst55) {
      pending55 = true;
      if (interruptEnabled && !mask55) {
        pending55 = false;
        interruptEnabled = false;
        _push16(pc);
        pc = I8085InterruptType.vectors[I8085InterruptType.rst55]!;
        halted = false;
        tStates += 12;
        _setBus(1, 1, 1);
        lastAction = 'RST 5.5 → 002CH';
        return true;
      }
      lastAction = 'RST 5.5 pending (masked/DI)';
      return false;
    }
    return false;
  }

  bool _checkCond(int cc) {
    switch (cc & 7) {
      case 0:
        return !zeroFlag;
      case 1:
        return zeroFlag;
      case 2:
        return !carryFlag;
      case 3:
        return carryFlag;
      case 4:
        return !parityFlag;
      case 5:
        return parityFlag;
      case 6:
        return !signFlag;
      default:
        return signFlag;
    }
  }

  void _add8(int val, {bool withCarry = false}) {
    final cyIn = (withCarry && carryFlag) ? 1 : 0;
    final res = a + (val & 0xFF) + cyIn;
    final ac = ((a & 0x0F) + (val & 0x0F) + cyIn) > 0x0F;
    f = (f & ~(flagAC | flagCY));
    if (ac) f |= flagAC;
    if (res > 0xFF) f |= flagCY;
    a = res & 0xFF;
    _updateFlagsSZP(a);
  }

  void _sub8(int val, {bool withBorrow = false, bool store = true}) {
    final cyIn = (withBorrow && carryFlag) ? 1 : 0;
    final rhs = (val & 0xFF) + cyIn;
    final res = a - rhs;
    final borrow = a < rhs;
    final ac = (a & 0x0F) >= ((val & 0x0F) + cyIn); // 8085 sets AC on no half-borrow
    f = (f & ~(flagAC | flagCY));
    if (ac) f |= flagAC;
    if (borrow) f |= flagCY;
    final byte = res & 0xFF;
    _updateFlagsSZP(byte);
    if (store) a = byte;
  }

  bool step() {
    if (halted) return false;
    _pushSnapshot();
    _setBus(0, 1, 1);

    final startPc = pc;
    final op = memory[pc];
    final b1 = memory[(pc + 1) & 0xFFFF];
    final b2 = memory[(pc + 2) & 0xFFFF];
    final w = b1 | (b2 << 8);
    final dis = I8085Disassembler.decodeAt(memory, pc);
    pc = (pc + dis.length) & 0xFFFF;
    var cycles = 4;

    // Warn if a conditional branch immediately follows INX/DCX!
    final isCondBranch =
        ((op & 0xC7) == 0xC2 || (op & 0xC7) == 0xC4 || (op & 0xC7) == 0xC0);
    if (_lastWasInxDcx && isCondBranch) {
      warnings.add(
        '8085A Flag Trap at ${_h4(startPc)}: INX/DCX does NOT modify Z/CY/S/P flags! Use MOV A,H; ORA L (or DCR) before branching.',
      );
    }
    _lastWasInxDcx = false;

    if (op == 0x76) {
      halted = true;
      _setBus(0, 0, 0);
      cycles = 5;
    } else if (op >= 0x40 && op <= 0x7F) {
      final dst = (op >> 3) & 7;
      final src = op & 7;
      _writeReg(dst, _readReg(src));
      cycles = (dst == 6 || src == 6) ? 7 : 4;
    } else if ((op & 0xC7) == 0x06) {
      final dst = (op >> 3) & 7;
      _writeReg(dst, b1);
      cycles = dst == 6 ? 10 : 7;
    } else if ((op & 0xCF) == 0x01) {
      _writePair((op >> 4) & 3, w);
      cycles = 10;
    } else if ((op & 0xCF) == 0x03) {
      final p = (op >> 4) & 3;
      _writePair(p, (_readPair(p) + 1) & 0xFFFF);
      _lastWasInxDcx = true;
      cycles = 6;
    } else if ((op & 0xCF) == 0x0B) {
      final p = (op >> 4) & 3;
      _writePair(p, (_readPair(p) - 1) & 0xFFFF);
      _lastWasInxDcx = true;
      cycles = 6;
    } else if ((op & 0xCF) == 0x09) {
      // DAD affects ONLY Carry (CY)!
      final sum = hl + _readPair((op >> 4) & 3);
      if (sum > 0xFFFF) {
        f |= flagCY;
      } else {
        f &= ~flagCY;
      }
      h = (sum >> 8) & 0xFF;
      l = sum & 0xFF;
      cycles = 10;
    } else if ((op & 0xC7) == 0x04) {
      // INR affects S, Z, AC, P and PRESERVES CY!
      final dst = (op >> 3) & 7;
      final old = _readReg(dst);
      final nv = (old + 1) & 0xFF;
      if ((old & 0x0F) == 0x0F) {
        f |= flagAC;
      } else {
        f &= ~flagAC;
      }
      _writeReg(dst, nv);
      _updateFlagsSZP(nv);
      cycles = dst == 6 ? 10 : 4;
    } else if ((op & 0xC7) == 0x05) {
      // DCR affects S, Z, AC, P and PRESERVES CY!
      final dst = (op >> 3) & 7;
      final old = _readReg(dst);
      final nv = (old - 1) & 0xFF;
      if ((old & 0x0F) != 0) {
        f |= flagAC;
      } else {
        f &= ~flagAC;
      }
      _writeReg(dst, nv);
      _updateFlagsSZP(nv);
      cycles = dst == 6 ? 10 : 4;
    } else if (op >= 0x80 && op <= 0xBF) {
      final src = op & 7;
      final val = _readReg(src);
      cycles = src == 6 ? 7 : 4;
      switch ((op >> 3) & 7) {
        case 0:
          _add8(val);
          break;
        case 1:
          _add8(val, withCarry: true);
          break;
        case 2:
          _sub8(val);
          break;
        case 3:
          _sub8(val, withBorrow: true);
          break;
        case 4: // ANA sets AC=1, CY=0 on 8085
          a &= val;
          f = (f & ~flagCY) | flagAC;
          _updateFlagsSZP(a);
          break;
        case 5: // XRA clears AC, CY
          a ^= val;
          f &= ~(flagAC | flagCY);
          _updateFlagsSZP(a);
          break;
        case 6: // ORA clears AC, CY
          a |= val;
          f &= ~(flagAC | flagCY);
          _updateFlagsSZP(a);
          break;
        case 7: // CMP
          _sub8(val, store: false);
          break;
      }
    } else if ((op & 0xCF) == 0xC5) {
      final p = (op >> 4) & 3;
      _push16(p == 3 ? psw : _readPair(p));
      cycles = 12;
    } else if ((op & 0xCF) == 0xC1) {
      final p = (op >> 4) & 3;
      final v = _pop16();
      if (p == 3) {
        a = (v >> 8) & 0xFF;
        f = v & 0xD5; // 8085 bits 5, 3, 1 always 0
      } else {
        _writePair(p, v);
      }
      cycles = 10;
    } else if ((op & 0xC7) == 0xC2) {
      if (_checkCond((op >> 3) & 7)) {
        pc = w;
        cycles = 10;
      } else {
        cycles = 7;
      }
    } else if ((op & 0xC7) == 0xC4) {
      if (_checkCond((op >> 3) & 7)) {
        _push16(pc);
        pc = w;
        cycles = 18;
      } else {
        cycles = 9;
      }
    } else if ((op & 0xC7) == 0xC0) {
      if (_checkCond((op >> 3) & 7)) {
        pc = _pop16();
        cycles = 12;
      } else {
        cycles = 6;
      }
    } else if ((op & 0xC7) == 0xC7) {
      _push16(pc);
      pc = op & 0x38;
      cycles = 12;
    } else {
      switch (op) {
        case 0x00:
          break;
        case 0x02:
          memory[bc] = a;
          _setBus(0, 0, 1);
          cycles = 7;
          break;
        case 0x0A:
          a = memory[bc];
          _setBus(0, 1, 0);
          cycles = 7;
          break;
        case 0x12:
          memory[de] = a;
          _setBus(0, 0, 1);
          cycles = 7;
          break;
        case 0x1A:
          a = memory[de];
          _setBus(0, 1, 0);
          cycles = 7;
          break;
        case 0x3A:
          a = memory[w];
          _setBus(0, 1, 0);
          cycles = 13;
          break;
        case 0x32:
          memory[w] = a;
          _setBus(0, 0, 1);
          cycles = 13;
          break;
        case 0x2A:
          l = memory[w];
          h = memory[(w + 1) & 0xFFFF];
          _setBus(0, 1, 0);
          cycles = 16;
          break;
        case 0x22:
          memory[w] = l;
          memory[(w + 1) & 0xFFFF] = h;
          _setBus(0, 0, 1);
          cycles = 16;
          break;
        case 0xEB:
          final td = d, te = e;
          d = h;
          e = l;
          h = td;
          l = te;
          break;
        case 0x07: // RLC
          final msb = (a >> 7) & 1;
          a = ((a << 1) | msb) & 0xFF;
          if (msb == 1) {
            f |= flagCY;
          } else {
            f &= ~flagCY;
          }
          break;
        case 0x0F: // RRC
          final lsb = a & 1;
          a = ((a >> 1) | (lsb << 7)) & 0xFF;
          if (lsb == 1) {
            f |= flagCY;
          } else {
            f &= ~flagCY;
          }
          break;
        case 0x17: // RAL
          final oldCy = carryFlag ? 1 : 0;
          final msb = (a >> 7) & 1;
          a = ((a << 1) | oldCy) & 0xFF;
          if (msb == 1) {
            f |= flagCY;
          } else {
            f &= ~flagCY;
          }
          break;
        case 0x1F: // RAR
          final oldCy = carryFlag ? 1 : 0;
          final lsb = a & 1;
          a = ((a >> 1) | (oldCy << 7)) & 0xFF;
          if (lsb == 1) {
            f |= flagCY;
          } else {
            f &= ~flagCY;
          }
          break;
        case 0x27: // DAA
          var adj = 0;
          var setCy = carryFlag;
          var setAc = false;
          if ((a & 0x0F) > 9 || auxCarryFlag) {
            adj += 0x06;
            if ((a & 0x0F) + 6 > 0x0F) setAc = true;
          }
          if (((a + adj) >> 4) > 9 || setCy) {
            adj += 0x60;
            setCy = true;
          }
          a = (a + adj) & 0xFF;
          f = (f & ~(flagAC | flagCY));
          if (setAc) f |= flagAC;
          if (setCy) f |= flagCY;
          _updateFlagsSZP(a);
          break;
        case 0x2F:
          a = (~a) & 0xFF;
          break;
        case 0x37:
          f |= flagCY;
          break;
        case 0x3F:
          f ^= flagCY;
          break;
        case 0xC6:
          _add8(b1);
          cycles = 7;
          break;
        case 0xCE:
          _add8(b1, withCarry: true);
          cycles = 7;
          break;
        case 0xD6:
          _sub8(b1);
          cycles = 7;
          break;
        case 0xDE:
          _sub8(b1, withBorrow: true);
          cycles = 7;
          break;
        case 0xE6:
          a &= b1;
          f = (f & ~flagCY) | flagAC;
          _updateFlagsSZP(a);
          cycles = 7;
          break;
        case 0xEE:
          a ^= b1;
          f &= ~(flagAC | flagCY);
          _updateFlagsSZP(a);
          cycles = 7;
          break;
        case 0xF6:
          a |= b1;
          f &= ~(flagAC | flagCY);
          _updateFlagsSZP(a);
          cycles = 7;
          break;
        case 0xFE:
          _sub8(b1, store: false);
          cycles = 7;
          break;
        case 0xC3:
          pc = w;
          cycles = 10;
          break;
        case 0xCD:
          _push16(pc);
          pc = w;
          cycles = 18;
          break;
        case 0xC9:
          pc = _pop16();
          cycles = 10;
          break;
        case 0xE9:
          pc = hl;
          cycles = 6;
          break;
        case 0xF9:
          sp = hl;
          cycles = 6;
          break;
        case 0xE3:
          final ml = memory[sp];
          final mh = memory[(sp + 1) & 0xFFFF];
          memory[sp] = l;
          memory[(sp + 1) & 0xFFFF] = h;
          l = ml;
          h = mh;
          cycles = 16;
          break;
        case 0xDB: // IN p8
          a = ioPorts[b1 & 0xFF];
          _setBus(1, 1, 0);
          cycles = 10;
          break;
        case 0xD3: // OUT p8
          ioPorts[b1 & 0xFF] = a;
          _setBus(1, 0, 1);
          cycles = 10;
          break;
        case 0xFB:
          interruptEnabled = true;
          break;
        case 0xF3:
          interruptEnabled = false;
          break;
        case 0x30: // SIM
          if ((a & 0x40) != 0) sod = (a & 0x80) != 0; // SOE enables SOD write
          if ((a & 0x10) != 0) pending75 = false; // R7.5 resets pending latch
          if ((a & 0x08) != 0) {
            mask75 = (a & 0x04) != 0;
            mask65 = (a & 0x02) != 0;
            mask55 = (a & 0x01) != 0;
          } else {
            warnings.add('SIM executed with MSE (bit 3) = 0; interrupt masks left unchanged.');
          }
          break;
        case 0x20: // RIM
          a = (sid ? 0x80 : 0) |
              (pending75 ? 0x40 : 0) |
              (pending65 ? 0x20 : 0) |
              (pending55 ? 0x10 : 0) |
              (interruptEnabled ? 0x08 : 0) |
              (mask75 ? 0x04 : 0) |
              (mask65 ? 0x02 : 0) |
              (mask55 ? 0x01 : 0);
          break;
        default:
          break;
      }
    }

    tStates += cycles;
    lastAction = '${_h4(startPc)}: ${dis.mnemonic} (${cycles}T)';
    return true;
  }

  int runUntilHalt({int maxSteps = maxRunSteps}) {
    var executed = 0;
    while (!halted && executed < maxSteps) {
      step();
      executed++;
    }
    if (!halted && executed >= maxSteps) {
      warnings.add('Watchdog stopped run after $maxSteps instructions (check for infinite loop).');
    }
    return executed;
  }

  String exportIntelHex() => Mcs51IntelHex.encode(_loadedProgram);
}
