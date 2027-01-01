import 'package:equatable/equatable.dart';

class DisasmLine extends Equatable {
  const DisasmLine({
    required this.address,
    required this.bytes,
    required this.mnemonic,
  });

  final int address;
  final List<int> bytes;
  final String mnemonic;

  String get addressHex =>
      (address & 0xFFFF).toRadixString(16).toUpperCase().padLeft(4, '0');
  String get bytesHex => bytes
      .map((b) => (b & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0'))
      .join(' ');

  @override
  List<Object?> get props => [address, bytes, mnemonic];
}

/// Pure-Dart MCS-51 disassembler covering standard opcode encodings cleanly.
class Mcs51Disassembler {
  const Mcs51Disassembler._();

  static String _h2(int v) =>
      '${(v & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0')}H';
  static String _h4(int v) =>
      '${(v & 0xFFFF).toRadixString(16).toUpperCase().padLeft(4, '0')}H';

  static String _sfrOrDirect(int addr) {
    switch (addr & 0xFF) {
      case 0x80:
        return 'P0';
      case 0x81:
        return 'SP';
      case 0x82:
        return 'DPL';
      case 0x83:
        return 'DPH';
      case 0x87:
        return 'PCON';
      case 0x88:
        return 'TCON';
      case 0x89:
        return 'TMOD';
      case 0x8A:
        return 'TL0';
      case 0x8B:
        return 'TL1';
      case 0x8C:
        return 'TH0';
      case 0x8D:
        return 'TH1';
      case 0x90:
        return 'P1';
      case 0x98:
        return 'SCON';
      case 0x99:
        return 'SBUF';
      case 0xA0:
        return 'P2';
      case 0xA8:
        return 'IE';
      case 0xB0:
        return 'P3';
      case 0xB8:
        return 'IP';
      case 0xD0:
        return 'PSW';
      case 0xE0:
        return 'ACC';
      case 0xF0:
        return 'B';
      default:
        return _h2(addr);
    }
  }

  static String _relTarget(int nextPc, int signedByte) {
    final off = signedByte >= 128 ? signedByte - 256 : signedByte;
    return _h4((nextPc + off) & 0xFFFF);
  }

  static List<DisasmLine> disassemble(Map<int, int> rom) {
    final out = <DisasmLine>[];
    final sorted = rom.keys.toList()..sort();
    var idx = 0;
    while (idx < sorted.length) {
      final addr = sorted[idx] & 0xFFFF;
      int rd(int off) => rom[(addr + off) & 0xFFFF] ?? 0;
      final op = rd(0);

      (int len, String text) decode() {
        // Check AJMP / ACALL patterns first
        if ((op & 0x1F) == 0x01) {
          final target = ((addr + 2) & 0xF800) | ((op & 0xE0) << 3) | rd(1);
          return (2, 'AJMP ${_h4(target)}');
        }
        if ((op & 0x1F) == 0x11) {
          final target = ((addr + 2) & 0xF800) | ((op & 0xE0) << 3) | rd(1);
          return (2, 'ACALL ${_h4(target)}');
        }
        // Rn register patterns
        if (op >= 0x78 && op <= 0x7F) return (2, 'MOV R${op - 0x78}, #${_h2(rd(1))}');
        if (op >= 0xE8 && op <= 0xEF) return (1, 'MOV A, R${op - 0xE8}');
        if (op >= 0xF8 && op <= 0xFF) return (1, 'MOV R${op - 0xF8}, A');
        if (op >= 0x28 && op <= 0x2F) return (1, 'ADD A, R${op - 0x28}');
        if (op >= 0x38 && op <= 0x3F) return (1, 'ADDC A, R${op - 0x38}');
        if (op >= 0x98 && op <= 0x9F) return (1, 'SUBB A, R${op - 0x98}');
        if (op >= 0x08 && op <= 0x0F) return (1, 'INC R${op - 0x08}');
        if (op >= 0x18 && op <= 0x1F) return (1, 'DEC R${op - 0x18}');
        if (op >= 0xD8 && op <= 0xDF) return (2, 'DJNZ R${op - 0xD8}, ${_relTarget(addr + 2, rd(1))}');
        if (op >= 0xB8 && op <= 0xBF) return (3, 'CJNE R${op - 0xB8}, #${_h2(rd(1))}, ${_relTarget(addr + 3, rd(2))}');

        switch (op) {
          case 0x00:
            return (1, 'NOP');
          case 0x02:
            return (3, 'LJMP ${_h4((rd(1) << 8) | rd(2))}');
          case 0x12:
            return (3, 'LCALL ${_h4((rd(1) << 8) | rd(2))}');
          case 0x22:
            return (1, 'RET');
          case 0x32:
            return (1, 'RETI');
          case 0x04:
            return (1, 'INC A');
          case 0x14:
            return (1, 'DEC A');
          case 0x23:
            return (1, 'RL A');
          case 0x33:
            return (1, 'RLC A');
          case 0x03:
            return (1, 'RR A');
          case 0x13:
            return (1, 'RRC A');
          case 0xC4:
            return (1, 'SWAP A');
          case 0xD4:
            return (1, 'DA A');
          case 0xE4:
            return (1, 'CLR A');
          case 0xF4:
            return (1, 'CPL A');
          case 0xA4:
            return (1, 'MUL AB');
          case 0x84:
            return (1, 'DIV AB');
          case 0xA3:
            return (1, 'INC DPTR');
          case 0x73:
            return (1, 'JMP @A+DPTR');
          case 0x93:
            return (1, 'MOVC A, @A+DPTR');
          case 0xE0:
            return (1, 'MOVX A, @DPTR');
          case 0xF0:
            return (1, 'MOVX @DPTR, A');
          case 0x74:
            return (2, 'MOV A, #${_h2(rd(1))}');
          case 0x75:
            return (3, 'MOV ${_sfrOrDirect(rd(1))}, #${_h2(rd(2))}');
          case 0xE5:
            return (2, 'MOV A, ${_sfrOrDirect(rd(1))}');
          case 0xF5:
            return (2, 'MOV ${_sfrOrDirect(rd(1))}, A');
          case 0x85:
            return (3, 'MOV ${_sfrOrDirect(rd(2))}, ${_sfrOrDirect(rd(1))}');
          case 0x90:
            return (3, 'MOV DPTR, #${_h4((rd(1) << 8) | rd(2))}');
          case 0x24:
            return (2, 'ADD A, #${_h2(rd(1))}');
          case 0x34:
            return (2, 'ADDC A, #${_h2(rd(1))}');
          case 0x94:
            return (2, 'SUBB A, #${_h2(rd(1))}');
          case 0x54:
            return (2, 'ANL A, #${_h2(rd(1))}');
          case 0x44:
            return (2, 'ORL A, #${_h2(rd(1))}');
          case 0x64:
            return (2, 'XRL A, #${_h2(rd(1))}');
          case 0x80:
            return (2, 'SJMP ${_relTarget(addr + 2, rd(1))}');
          case 0x60:
            return (2, 'JZ ${_relTarget(addr + 2, rd(1))}');
          case 0x70:
            return (2, 'JNZ ${_relTarget(addr + 2, rd(1))}');
          case 0x40:
            return (2, 'JC ${_relTarget(addr + 2, rd(1))}');
          case 0x50:
            return (2, 'JNC ${_relTarget(addr + 2, rd(1))}');
          case 0x20:
            return (3, 'JB ${_h2(rd(1))}, ${_relTarget(addr + 3, rd(2))}');
          case 0x30:
            return (3, 'JNB ${_h2(rd(1))}, ${_relTarget(addr + 3, rd(2))}');
          case 0x10:
            return (3, 'JBC ${_h2(rd(1))}, ${_relTarget(addr + 3, rd(2))}');
          case 0xD2:
            return (2, 'SETB ${_h2(rd(1))}');
          case 0xC2:
            return (2, 'CLR ${_h2(rd(1))}');
          case 0xB2:
            return (2, 'CPL ${_h2(rd(1))}');
          case 0xD3:
            return (1, 'SETB C');
          case 0xC3:
            return (1, 'CLR C');
          case 0xB3:
            return (1, 'CPL C');
          case 0xC0:
            return (2, 'PUSH ${_sfrOrDirect(rd(1))}');
          case 0xD0:
            return (2, 'POP ${_sfrOrDirect(rd(1))}');
          case 0xB4:
            return (3, 'CJNE A, #${_h2(rd(1))}, ${_relTarget(addr + 3, rd(2))}');
          default:
            return (1, 'DB ${_h2(op)}');
        }
      }

      final (len, text) = decode();
      final bytes = List.generate(len, (i) => rd(i));
      out.add(DisasmLine(address: addr, bytes: bytes, mnemonic: text));
      while (idx < sorted.length && (sorted[idx] & 0xFFFF) < addr + len) {
        idx++;
      }
    }
    return out;
  }
}
