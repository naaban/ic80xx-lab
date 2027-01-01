import 'package:equatable/equatable.dart';

class I8085AssembledLine extends Equatable {
  const I8085AssembledLine({
    required this.address,
    required this.bytes,
    required this.sourceLineNumber,
    required this.text,
  });

  final int address;
  final List<int> bytes;
  final int sourceLineNumber;
  final String text;

  @override
  List<Object?> get props => [address, bytes, sourceLineNumber, text];
}

class I8085AssemblyResult extends Equatable {
  const I8085AssemblyResult({
    required this.memory,
    required this.lines,
    required this.errors,
    required this.symbols,
    required this.entryAddress,
  });

  final Map<int, int> memory;
  final List<I8085AssembledLine> lines;
  final List<String> errors;
  final Map<String, int> symbols;
  final int entryAddress;

  bool get isSuccess => errors.isEmpty;

  @override
  List<Object?> get props => [memory, lines, errors, symbols, entryAddress];
}

/// Pure-Dart 2-pass Intel 8085A assembler with real opcode encoding.
class I8085Assembler {
  const I8085Assembler._();

  static const _regCode = {
    'B': 0,
    'C': 1,
    'D': 2,
    'E': 3,
    'H': 4,
    'L': 5,
    'M': 6,
    'A': 7,
  };

  static const _rpCode = {
    'B': 0,
    'BC': 0,
    'D': 1,
    'DE': 1,
    'H': 2,
    'HL': 2,
    'SP': 3,
  };

  static const _pushPopCode = {
    'B': 0,
    'BC': 0,
    'D': 1,
    'DE': 1,
    'H': 2,
    'HL': 2,
    'PSW': 3,
  };

  static const _condCode = {
    'NZ': 0,
    'Z': 1,
    'NC': 2,
    'C': 3,
    'PO': 4,
    'PE': 5,
    'P': 6,
    'M': 7,
  };

  static int? _parseNumber(String raw, Map<String, int> symbols) {
    final s = raw.trim().toUpperCase();
    if (s.isEmpty) return null;
    if (symbols.containsKey(s)) return symbols[s];
    if (s.startsWith('0X')) return int.tryParse(s.substring(2), radix: 16);
    if (s.endsWith('H')) {
      final body = s.substring(0, s.length - 1);
      return int.tryParse(body, radix: 16);
    }
    if (s.endsWith('B') && s.length > 1) {
      final body = s.substring(0, s.length - 1);
      if (RegExp(r'^[01]+$').hasMatch(body)) {
        return int.tryParse(body, radix: 2);
      }
    }
    if (s.endsWith('D') && s.length > 1) {
      return int.tryParse(s.substring(0, s.length - 1), radix: 10);
    }
    if (s.startsWith("'") && s.endsWith("'") && s.length == 3) {
      return s.codeUnitAt(1);
    }
    final dec = int.tryParse(s, radix: 10);
    if (dec != null) return dec;
    // Allow unprefixed hex literals if all chars are hex digits.
    if (RegExp(r'^[0-9][0-9A-F]*$').hasMatch(s)) {
      return int.tryParse(s, radix: 16);
    }
    return null;
  }

  static int _instrSize(String mn, List<String> ops) {
    switch (mn) {
      case 'NOP':
      case 'HLT':
      case 'XCHG':
      case 'DAA':
      case 'RLC':
      case 'RRC':
      case 'RAL':
      case 'RAR':
      case 'CMA':
      case 'CMC':
      case 'STC':
      case 'RET':
      case 'RNZ':
      case 'RZ':
      case 'RNC':
      case 'RC':
      case 'RPO':
      case 'RPE':
      case 'RP':
      case 'RM':
      case 'PCHL':
      case 'XTHL':
      case 'SPHL':
      case 'EI':
      case 'DI':
      case 'SIM':
      case 'RIM':
      case 'MOV':
      case 'ADD':
      case 'ADC':
      case 'SUB':
      case 'SBB':
      case 'ANA':
      case 'XRA':
      case 'ORA':
      case 'CMP':
      case 'INR':
      case 'DCR':
      case 'INX':
      case 'DCX':
      case 'DAD':
      case 'LDAX':
      case 'STAX':
      case 'PUSH':
      case 'POP':
      case 'RST':
        return 1;
      case 'MVI':
      case 'ADI':
      case 'ACI':
      case 'SUI':
      case 'SBI':
      case 'ANI':
      case 'XRI':
      case 'ORI':
      case 'CPI':
      case 'IN':
      case 'OUT':
        return 2;
      case 'LXI':
      case 'LDA':
      case 'STA':
      case 'LHLD':
      case 'SHLD':
      case 'JMP':
      case 'JNZ':
      case 'JZ':
      case 'JNC':
      case 'JC':
      case 'JPO':
      case 'JPE':
      case 'JP':
      case 'JM':
      case 'CALL':
      case 'CNZ':
      case 'CZ':
      case 'CNC':
      case 'CC':
      case 'CPO':
      case 'CPE':
      case 'CP':
      case 'CM':
        return 3;
      default:
        return ops.isEmpty ? 0 : 0;
    }
  }

  static List<String> _splitOperands(String raw) {
    if (raw.trim().isEmpty) return const [];
    return raw.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  }

  static ({String? label, String mnemonic, List<String> operands})? _parseLine(
    String raw,
  ) {
    final noComment = raw.split(';').first.trim();
    if (noComment.isEmpty) return null;
    String? label;
    var rest = noComment;
    final colonIdx = rest.indexOf(':');
    if (colonIdx > 0) {
      label = rest.substring(0, colonIdx).trim().toUpperCase();
      rest = rest.substring(colonIdx + 1).trim();
    }
    if (rest.isEmpty) {
      return (label: label, mnemonic: '', operands: const []);
    }
    final parts = rest.split(RegExp(r'\s+'));
    final mn = parts.first.toUpperCase();
    final opStr = rest.substring(parts.first.length).trim();
    return (label: label, mnemonic: mn, operands: _splitOperands(opStr));
  }

  static I8085AssemblyResult assemble(String source) {
    final rawLines = source.split('\n');
    final symbols = <String, int>{};
    final errors = <String>[];
    var pc = 0x2000;
    int? entryAddress;

    // Pass 1: collect labels, EQU, and calculate addresses
    for (var idx = 0; idx < rawLines.length; idx++) {
      final parsed = _parseLine(rawLines[idx]);
      if (parsed == null) continue;
      final mn = parsed.mnemonic;
      if (parsed.label != null) {
        if (mn == 'EQU' && parsed.operands.isNotEmpty) {
          final v = _parseNumber(parsed.operands.first, symbols);
          if (v != null) symbols[parsed.label!] = v & 0xFFFF;
          continue;
        }
        symbols[parsed.label!] = pc & 0xFFFF;
      }
      if (mn.isEmpty) continue;
      if (mn == 'ORG') {
        if (parsed.operands.isEmpty) {
          errors.add('Line ${idx + 1}: ORG requires an address');
          continue;
        }
        final addr = _parseNumber(parsed.operands.first, symbols);
        if (addr == null) {
          errors.add('Line ${idx + 1}: Invalid ORG address "${parsed.operands.first}"');
          continue;
        }
        pc = addr & 0xFFFF;
        entryAddress ??= pc;
        continue;
      }
      if (mn == 'EQU') continue;
      if (mn == 'DB') {
        pc = (pc + parsed.operands.length) & 0xFFFF;
        continue;
      }
      if (mn == 'DW') {
        pc = (pc + parsed.operands.length * 2) & 0xFFFF;
        continue;
      }
      if (mn == 'DS') {
        final count =
            parsed.operands.isNotEmpty ? (_parseNumber(parsed.operands.first, symbols) ?? 0) : 0;
        pc = (pc + count) & 0xFFFF;
        continue;
      }
      entryAddress ??= pc;
      final sz = _instrSize(mn, parsed.operands);
      if (sz == 0) {
        errors.add('Line ${idx + 1}: Unknown mnemonic "$mn"');
        continue;
      }
      pc = (pc + sz) & 0xFFFF;
    }

    // Pass 2: encode bytes
    final memory = <int, int>{};
    final lines = <I8085AssembledLine>[];
    pc = 0x2000;

    for (var idx = 0; idx < rawLines.length; idx++) {
      final raw = rawLines[idx];
      final parsed = _parseLine(raw);
      if (parsed == null) continue;
      final mn = parsed.mnemonic;
      if (mn.isEmpty || mn == 'EQU') continue;
      final ops = parsed.operands;

      if (mn == 'ORG') {
        final addr = ops.isNotEmpty ? _parseNumber(ops.first, symbols) : null;
        if (addr != null) pc = addr & 0xFFFF;
        continue;
      }
      if (mn == 'DB') {
        final bytes = <int>[];
        for (final op in ops) {
          final v = _parseNumber(op, symbols);
          if (v == null) {
            errors.add('Line ${idx + 1}: Invalid DB byte "$op"');
            bytes.add(0);
          } else {
            bytes.add(v & 0xFF);
          }
        }
        for (var i = 0; i < bytes.length; i++) {
          memory[(pc + i) & 0xFFFF] = bytes[i];
        }
        lines.add(I8085AssembledLine(
          address: pc,
          bytes: bytes,
          sourceLineNumber: idx + 1,
          text: raw.trim(),
        ));
        pc = (pc + bytes.length) & 0xFFFF;
        continue;
      }
      if (mn == 'DW') {
        final bytes = <int>[];
        for (final op in ops) {
          final v = _parseNumber(op, symbols) ?? 0;
          bytes.add(v & 0xFF);
          bytes.add((v >> 8) & 0xFF);
        }
        for (var i = 0; i < bytes.length; i++) {
          memory[(pc + i) & 0xFFFF] = bytes[i];
        }
        lines.add(I8085AssembledLine(
          address: pc,
          bytes: bytes,
          sourceLineNumber: idx + 1,
          text: raw.trim(),
        ));
        pc = (pc + bytes.length) & 0xFFFF;
        continue;
      }
      if (mn == 'DS') {
        final count = ops.isNotEmpty ? (_parseNumber(ops.first, symbols) ?? 0) : 0;
        for (var i = 0; i < count; i++) {
          memory[(pc + i) & 0xFFFF] = 0;
        }
        pc = (pc + count) & 0xFFFF;
        continue;
      }

      final encoded = _encode(mn, ops, symbols, idx + 1, errors);
      if (encoded == null) continue;
      for (var i = 0; i < encoded.length; i++) {
        memory[(pc + i) & 0xFFFF] = encoded[i];
      }
      lines.add(I8085AssembledLine(
        address: pc,
        bytes: encoded,
        sourceLineNumber: idx + 1,
        text: raw.trim(),
      ));
      pc = (pc + encoded.length) & 0xFFFF;
    }

    return I8085AssemblyResult(
      memory: memory,
      lines: lines,
      errors: errors,
      symbols: symbols,
      entryAddress: entryAddress ?? 0x2000,
    );
  }

  static List<int>? _encode(
    String mn,
    List<String> ops,
    Map<String, int> symbols,
    int lineNo,
    List<String> errors,
  ) {
    int? r(String name) => _regCode[name.toUpperCase()];
    int? rp(String name) => _rpCode[name.toUpperCase()];
    int? pp(String name) => _pushPopCode[name.toUpperCase()];
    int reqByte(int opIdx) {
      if (opIdx >= ops.length) {
        errors.add('Line $lineNo: $mn missing operand');
        return 0;
      }
      final v = _parseNumber(ops[opIdx], symbols);
      if (v == null) {
        errors.add('Line $lineNo: Invalid byte "${ops[opIdx]}"');
        return 0;
      }
      return v & 0xFF;
    }

    int reqWord(int opIdx) {
      if (opIdx >= ops.length) {
        errors.add('Line $lineNo: $mn missing address/immediate');
        return 0;
      }
      final v = _parseNumber(ops[opIdx], symbols);
      if (v == null) {
        errors.add('Line $lineNo: Invalid 16-bit value "${ops[opIdx]}"');
        return 0;
      }
      return v & 0xFFFF;
    }

    switch (mn) {
      case 'NOP':
        return const [0x00];
      case 'HLT':
        return const [0x76];
      case 'XCHG':
        return const [0xEB];
      case 'DAA':
        return const [0x27];
      case 'RLC':
        return const [0x07];
      case 'RRC':
        return const [0x0F];
      case 'RAL':
        return const [0x17];
      case 'RAR':
        return const [0x1F];
      case 'CMA':
        return const [0x2F];
      case 'CMC':
        return const [0x3F];
      case 'STC':
        return const [0x37];
      case 'PCHL':
        return const [0xE9];
      case 'XTHL':
        return const [0xE3];
      case 'SPHL':
        return const [0xF9];
      case 'EI':
        return const [0xFB];
      case 'DI':
        return const [0xF3];
      case 'SIM':
        return const [0x30];
      case 'RIM':
        return const [0x20];
      case 'RET':
        return const [0xC9];
      case 'MOV':
        if (ops.length != 2) {
          errors.add('Line $lineNo: MOV requires 2 operands');
          return null;
        }
        final dst = r(ops[0]);
        final src = r(ops[1]);
        if (dst == null || src == null || (dst == 6 && src == 6)) {
          errors.add('Line $lineNo: Invalid MOV operands "${ops.join(', ')}"');
          return null;
        }
        return [0x40 | (dst << 3) | src];
      case 'MVI':
        if (ops.length != 2) {
          errors.add('Line $lineNo: MVI requires 2 operands');
          return null;
        }
        final dst = r(ops[0]);
        if (dst == null) {
          errors.add('Line $lineNo: Invalid MVI register "${ops[0]}"');
          return null;
        }
        return [0x06 | (dst << 3), reqByte(1)];
      case 'LXI':
        if (ops.length != 2) {
          errors.add('Line $lineNo: LXI requires 2 operands');
          return null;
        }
        final p = rp(ops[0]);
        if (p == null) {
          errors.add('Line $lineNo: Invalid LXI pair "${ops[0]}"');
          return null;
        }
        final w = reqWord(1);
        return [0x01 | (p << 4), w & 0xFF, (w >> 8) & 0xFF];
      case 'LDA':
        final w = reqWord(0);
        return [0x3A, w & 0xFF, (w >> 8) & 0xFF];
      case 'STA':
        final w = reqWord(0);
        return [0x32, w & 0xFF, (w >> 8) & 0xFF];
      case 'LHLD':
        final w = reqWord(0);
        return [0x2A, w & 0xFF, (w >> 8) & 0xFF];
      case 'SHLD':
        final w = reqWord(0);
        return [0x22, w & 0xFF, (w >> 8) & 0xFF];
      case 'LDAX':
        final p = ops.isNotEmpty ? rp(ops[0]) : null;
        if (p != 0 && p != 1) {
          errors.add('Line $lineNo: LDAX only accepts B or D');
          return null;
        }
        return [p == 0 ? 0x0A : 0x1A];
      case 'STAX':
        final p = ops.isNotEmpty ? rp(ops[0]) : null;
        if (p != 0 && p != 1) {
          errors.add('Line $lineNo: STAX only accepts B or D');
          return null;
        }
        return [p == 0 ? 0x02 : 0x12];
      case 'ADD':
      case 'ADC':
      case 'SUB':
      case 'SBB':
      case 'ANA':
      case 'XRA':
      case 'ORA':
      case 'CMP':
        final base = const {
          'ADD': 0x80,
          'ADC': 0x88,
          'SUB': 0x90,
          'SBB': 0x98,
          'ANA': 0xA0,
          'XRA': 0xA8,
          'ORA': 0xB0,
          'CMP': 0xB8,
        }[mn]!;
        final s = ops.isNotEmpty ? r(ops[0]) : null;
        if (s == null) {
          errors.add('Line $lineNo: Invalid $mn operand');
          return null;
        }
        return [base | s];
      case 'ADI':
        return [0xC6, reqByte(0)];
      case 'ACI':
        return [0xCE, reqByte(0)];
      case 'SUI':
        return [0xD6, reqByte(0)];
      case 'SBI':
        return [0xDE, reqByte(0)];
      case 'ANI':
        return [0xE6, reqByte(0)];
      case 'XRI':
        return [0xEE, reqByte(0)];
      case 'ORI':
        return [0xF6, reqByte(0)];
      case 'CPI':
        return [0xFE, reqByte(0)];
      case 'INR':
      case 'DCR':
        final s = ops.isNotEmpty ? r(ops[0]) : null;
        if (s == null) {
          errors.add('Line $lineNo: Invalid $mn operand');
          return null;
        }
        return [(mn == 'INR' ? 0x04 : 0x05) | (s << 3)];
      case 'INX':
      case 'DCX':
      case 'DAD':
        final p = ops.isNotEmpty ? rp(ops[0]) : null;
        if (p == null) {
          errors.add('Line $lineNo: Invalid $mn register pair');
          return null;
        }
        final base = mn == 'INX' ? 0x03 : (mn == 'DCX' ? 0x0B : 0x09);
        return [base | (p << 4)];
      case 'PUSH':
      case 'POP':
        final p = ops.isNotEmpty ? pp(ops[0]) : null;
        if (p == null) {
          errors.add('Line $lineNo: Invalid $mn register pair');
          return null;
        }
        return [(mn == 'PUSH' ? 0xC5 : 0xC1) | (p << 4)];
      case 'IN':
        return [0xDB, reqByte(0)];
      case 'OUT':
        return [0xD3, reqByte(0)];
      case 'JMP':
        final w = reqWord(0);
        return [0xC3, w & 0xFF, (w >> 8) & 0xFF];
      case 'CALL':
        final w = reqWord(0);
        return [0xCD, w & 0xFF, (w >> 8) & 0xFF];
      case 'RST':
        final n = ops.isNotEmpty ? _parseNumber(ops[0], symbols) : null;
        if (n == null || n < 0 || n > 7) {
          errors.add('Line $lineNo: RST requires 0..7');
          return null;
        }
        return [0xC7 | (n << 3)];
      default:
        if (mn.startsWith('J') && _condCode.containsKey(mn.substring(1))) {
          final w = reqWord(0);
          return [0xC2 | (_condCode[mn.substring(1)]! << 3), w & 0xFF, (w >> 8) & 0xFF];
        }
        if (mn.startsWith('C') && _condCode.containsKey(mn.substring(1))) {
          final w = reqWord(0);
          return [0xC4 | (_condCode[mn.substring(1)]! << 3), w & 0xFF, (w >> 8) & 0xFF];
        }
        if (mn.startsWith('R') && _condCode.containsKey(mn.substring(1))) {
          return [0xC0 | (_condCode[mn.substring(1)]! << 3)];
        }
        errors.add('Line $lineNo: Unsupported mnemonic "$mn"');
        return null;
    }
  }
}

/// Compact Intel 8085A disassembler from raw memory bytes.
class I8085Disassembler {
  const I8085Disassembler._();

  static const _rNames = ['B', 'C', 'D', 'E', 'H', 'L', 'M', 'A'];
  static const _rpNames = ['B', 'D', 'H', 'SP'];
  static const _ppNames = ['B', 'D', 'H', 'PSW'];
  static const _cNames = ['NZ', 'Z', 'NC', 'C', 'PO', 'PE', 'P', 'M'];

  static String _h2(int v) =>
      '${(v & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0')}H';
  static String _h4(int v) =>
      '${(v & 0xFFFF).toRadixString(16).toUpperCase().padLeft(4, '0')}H';

  static ({String mnemonic, int length}) decodeAt(List<int> mem, int addr) {
    final op = mem[addr & 0xFFFF];
    final b1 = mem[(addr + 1) & 0xFFFF];
    final b2 = mem[(addr + 2) & 0xFFFF];
    final w = b1 | (b2 << 8);

    if (op == 0x76) return (mnemonic: 'HLT', length: 1);
    if (op >= 0x40 && op <= 0x7F) {
      return (mnemonic: 'MOV ${_rNames[(op >> 3) & 7]}, ${_rNames[op & 7]}', length: 1);
    }
    if (op >= 0x80 && op <= 0xBF) {
      const names = ['ADD', 'ADC', 'SUB', 'SBB', 'ANA', 'XRA', 'ORA', 'CMP'];
      return (mnemonic: '${names[(op >> 3) & 7]} ${_rNames[op & 7]}', length: 1);
    }
    if ((op & 0xC7) == 0x06) {
      return (mnemonic: 'MVI ${_rNames[(op >> 3) & 7]}, ${_h2(b1)}', length: 2);
    }
    if ((op & 0xC7) == 0x04) {
      return (mnemonic: 'INR ${_rNames[(op >> 3) & 7]}', length: 1);
    }
    if ((op & 0xC7) == 0x05) {
      return (mnemonic: 'DCR ${_rNames[(op >> 3) & 7]}', length: 1);
    }
    if ((op & 0xCF) == 0x01) {
      return (mnemonic: 'LXI ${_rpNames[(op >> 4) & 3]}, ${_h4(w)}', length: 3);
    }
    if ((op & 0xCF) == 0x03) {
      return (mnemonic: 'INX ${_rpNames[(op >> 4) & 3]}', length: 1);
    }
    if ((op & 0xCF) == 0x0B) {
      return (mnemonic: 'DCX ${_rpNames[(op >> 4) & 3]}', length: 1);
    }
    if ((op & 0xCF) == 0x09) {
      return (mnemonic: 'DAD ${_rpNames[(op >> 4) & 3]}', length: 1);
    }
    if ((op & 0xCF) == 0xC5) {
      return (mnemonic: 'PUSH ${_ppNames[(op >> 4) & 3]}', length: 1);
    }
    if ((op & 0xCF) == 0xC1) {
      return (mnemonic: 'POP ${_ppNames[(op >> 4) & 3]}', length: 1);
    }
    if ((op & 0xC7) == 0xC2) {
      return (mnemonic: 'J${_cNames[(op >> 3) & 7]} ${_h4(w)}', length: 3);
    }
    if ((op & 0xC7) == 0xC4) {
      return (mnemonic: 'C${_cNames[(op >> 3) & 7]} ${_h4(w)}', length: 3);
    }
    if ((op & 0xC7) == 0xC0) {
      return (mnemonic: 'R${_cNames[(op >> 3) & 7]}', length: 1);
    }
    if ((op & 0xC7) == 0xC7) {
      return (mnemonic: 'RST ${(op >> 3) & 7}', length: 1);
    }

    switch (op) {
      case 0x00:
        return (mnemonic: 'NOP', length: 1);
      case 0x02:
        return (mnemonic: 'STAX B', length: 1);
      case 0x0A:
        return (mnemonic: 'LDAX B', length: 1);
      case 0x12:
        return (mnemonic: 'STAX D', length: 1);
      case 0x1A:
        return (mnemonic: 'LDAX D', length: 1);
      case 0x07:
        return (mnemonic: 'RLC', length: 1);
      case 0x0F:
        return (mnemonic: 'RRC', length: 1);
      case 0x17:
        return (mnemonic: 'RAL', length: 1);
      case 0x1F:
        return (mnemonic: 'RAR', length: 1);
      case 0x20:
        return (mnemonic: 'RIM', length: 1);
      case 0x22:
        return (mnemonic: 'SHLD ${_h4(w)}', length: 3);
      case 0x27:
        return (mnemonic: 'DAA', length: 1);
      case 0x2A:
        return (mnemonic: 'LHLD ${_h4(w)}', length: 3);
      case 0x2F:
        return (mnemonic: 'CMA', length: 1);
      case 0x30:
        return (mnemonic: 'SIM', length: 1);
      case 0x32:
        return (mnemonic: 'STA ${_h4(w)}', length: 3);
      case 0x37:
        return (mnemonic: 'STC', length: 1);
      case 0x3A:
        return (mnemonic: 'LDA ${_h4(w)}', length: 3);
      case 0x3F:
        return (mnemonic: 'CMC', length: 1);
      case 0xC3:
        return (mnemonic: 'JMP ${_h4(w)}', length: 3);
      case 0xC6:
        return (mnemonic: 'ADI ${_h2(b1)}', length: 2);
      case 0xC9:
        return (mnemonic: 'RET', length: 1);
      case 0xCD:
        return (mnemonic: 'CALL ${_h4(w)}', length: 3);
      case 0xCE:
        return (mnemonic: 'ACI ${_h2(b1)}', length: 2);
      case 0xD3:
        return (mnemonic: 'OUT ${_h2(b1)}', length: 2);
      case 0xD6:
        return (mnemonic: 'SUI ${_h2(b1)}', length: 2);
      case 0xDB:
        return (mnemonic: 'IN ${_h2(b1)}', length: 2);
      case 0xDE:
        return (mnemonic: 'SBI ${_h2(b1)}', length: 2);
      case 0xE3:
        return (mnemonic: 'XTHL', length: 1);
      case 0xE6:
        return (mnemonic: 'ANI ${_h2(b1)}', length: 2);
      case 0xE9:
        return (mnemonic: 'PCHL', length: 1);
      case 0xEB:
        return (mnemonic: 'XCHG', length: 1);
      case 0xEE:
        return (mnemonic: 'XRI ${_h2(b1)}', length: 2);
      case 0xF3:
        return (mnemonic: 'DI', length: 1);
      case 0xF6:
        return (mnemonic: 'ORI ${_h2(b1)}', length: 2);
      case 0xF9:
        return (mnemonic: 'SPHL', length: 1);
      case 0xFB:
        return (mnemonic: 'EI', length: 1);
      case 0xFE:
        return (mnemonic: 'CPI ${_h2(b1)}', length: 2);
      default:
        return (mnemonic: 'DB ${_h2(op)}', length: 1);
    }
  }
}
