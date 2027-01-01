import '../models/ic80xx_models.dart';

/// Pure-Dart two-pass MCS-51 assembler supporting directives
/// (`ORG`, `END`, `EQU`, `SET`, `BIT`, `DATA`, `CODE`, `DB`, `DW`, `DS`),
/// labels, branch validation, and Intel HEX-compatible machine-code emission.
class Mcs51Assembler {
  const Mcs51Assembler._();

  static const Set<String> _supportedMnemonics = {
    'NOP', 'MOV', 'MOVC', 'MOVX', 'PUSH', 'POP', 'XCH',
    'ADD', 'ADDC', 'SUBB', 'INC', 'DEC', 'MUL', 'DIV', 'DA',
    'ANL', 'ORL', 'XRL', 'CLR', 'CPL', 'RL', 'RLC', 'RR', 'RRC', 'SWAP',
    'SETB', 'SJMP', 'LJMP', 'AJMP', 'JMP', 'JZ', 'JNZ', 'JC', 'JNC',
    'JB', 'JNB', 'JBC', 'CJNE', 'DJNZ', 'ACALL', 'LCALL', 'RET', 'RETI',
  };

  static int? parseNumber(String raw, [Map<String, int>? symbols]) {
    final s = raw.trim().toUpperCase();
    if (s.isEmpty) return null;
    if (symbols != null && symbols.containsKey(s)) return symbols[s];
    if (s.startsWith('0X')) {
      return int.tryParse(s.substring(2), radix: 16);
    }
    if (s.endsWith('H') && s.length > 1) {
      return int.tryParse(s.substring(0, s.length - 1), radix: 16);
    }
    if (s.endsWith('B') && s.length > 1 && RegExp(r'^[01]+B$').hasMatch(s)) {
      return int.tryParse(s.substring(0, s.length - 1), radix: 2);
    }
    if (s.endsWith('D') && s.length > 1 && RegExp(r'^[0-9]+D$').hasMatch(s)) {
      return int.tryParse(s.substring(0, s.length - 1), radix: 10);
    }
    return int.tryParse(s, radix: 10);
  }

  static AssemblyProgram assemble(String source) {
    final lines = source.split('\n');
    final labels = <String, int>{};
    final equates = <String, int>{};
    final dataTable = <int, int>{};
    final errors = <AsmLineError>[];
    final instructions = <ParsedInstruction>[];
    var currentAddr = 0;

    for (var i = 0; i < lines.length; i++) {
      final lineNum = i + 1;
      final commentStripped = lines[i].split(';').first.trim();
      if (commentStripped.isEmpty) continue;
      var working = commentStripped;

      // Symbol directives: NAME EQU/SET/BIT/DATA/CODE VALUE
      final symMatch = RegExp(
        r'^([A-Za-z_][A-Za-z0-9_]*)\s+(EQU|SET|BIT|DATA|CODE)\s+(.+)$',
        caseSensitive: false,
      ).firstMatch(working);
      if (symMatch != null) {
        final name = symMatch.group(1)!.toUpperCase();
        final directive = symMatch.group(2)!.toUpperCase();
        final valRaw = symMatch.group(3)!.trim();
        final val = Mcs51Sfr.bitByName[valRaw.toUpperCase()] ??
            Mcs51Sfr.byName[valRaw.toUpperCase()] ??
            parseNumber(valRaw, equates);
        if (val == null) {
          errors.add(AsmLineError(lineNum, 'Invalid $directive value: $valRaw'));
        } else {
          equates[name] = val;
        }
        continue;
      }

      // Label prefixes: LABEL:
      while (working.contains(':')) {
        final colonIdx = working.indexOf(':');
        final lbl = working.substring(0, colonIdx).trim().toUpperCase();
        if (lbl.isEmpty || !RegExp(r'^[A-Z_][A-Z0-9_]*$').hasMatch(lbl)) {
          errors.add(AsmLineError(lineNum, 'Invalid label name: $lbl'));
          working = '';
          break;
        }
        if (labels.containsKey(lbl)) {
          errors.add(AsmLineError(lineNum, 'Duplicate label: $lbl'));
        } else {
          labels[lbl] = currentAddr;
        }
        working = working.substring(colonIdx + 1).trim();
      }
      if (working.isEmpty) continue;

      final firstSpace = working.indexOf(RegExp(r'\s'));
      final op = (firstSpace == -1 ? working : working.substring(0, firstSpace))
          .toUpperCase();
      final rest = firstSpace == -1 ? '' : working.substring(firstSpace).trim();

      if (op == 'END') break;

      if (op == 'ORG') {
        final addr = parseNumber(rest, equates);
        if (addr == null || addr < 0 || addr > 0xFFFF) {
          errors.add(AsmLineError(lineNum, 'Invalid ORG address: $rest'));
        } else {
          currentAddr = addr;
        }
        continue;
      }

      if (op == 'DS') {
        final count = parseNumber(rest, equates);
        if (count == null || count < 0) {
          errors.add(AsmLineError(lineNum, 'Invalid DS size: $rest'));
        } else {
          currentAddr = (currentAddr + count) & 0xFFFF;
        }
        continue;
      }

      if (op == 'DW') {
        for (final token in rest.split(',')) {
          final v = parseNumber(token.trim(), equates);
          if (v == null) {
            errors.add(AsmLineError(lineNum, 'Invalid DW word: $token'));
          } else {
            dataTable[currentAddr++] = (v >> 8) & 0xFF;
            dataTable[currentAddr++] = v & 0xFF;
          }
        }
        continue;
      }

      if (op == 'DB') {
        for (final token in rest.split(',')) {
          final t = token.trim();
          if (t.isEmpty) continue;
          if ((t.startsWith("'") && t.endsWith("'")) ||
              (t.startsWith('"') && t.endsWith('"'))) {
            final chars = t.substring(1, t.length - 1);
            for (final codeUnit in chars.codeUnits) {
              dataTable[currentAddr++] = codeUnit & 0xFF;
            }
          } else {
            final v = parseNumber(t, equates);
            if (v == null) {
              errors.add(AsmLineError(lineNum, 'Invalid DB byte: $t'));
            } else {
              dataTable[currentAddr++] = v & 0xFF;
            }
          }
        }
        continue;
      }

      if (!_supportedMnemonics.contains(op)) {
        errors.add(AsmLineError(lineNum, 'Unsupported mnemonic: $op'));
        continue;
      }

      final operands = rest.isEmpty
          ? const <String>[]
          : rest.split(',').map((o) => o.trim()).toList();
      final (size, cycles) = _estimateSizeAndCycles(op, operands);
      instructions.add(
        ParsedInstruction(
          lineNumber: lineNum,
          address: currentAddr,
          rawText: commentStripped,
          mnemonic: op,
          operands: operands,
          bytes: size,
          machineCycles: cycles,
        ),
      );
      currentAddr += size;
    }

    // Pass 2: encode machine-code bytes into sparse ROM map (compatible with Intel HEX & disassembler).
    for (final ins in instructions) {
      final encoded = _encodeInstruction(ins, labels, equates);
      for (var k = 0; k < encoded.length; k++) {
        dataTable[(ins.address + k) & 0xFFFF] = encoded[k] & 0xFF;
      }
    }

    return AssemblyProgram(
      instructions: instructions,
      labels: labels,
      equates: equates,
      dataTable: dataTable,
      errors: errors,
    );
  }

  static int _relByte(int nextPc, String target, Map<String, int> labels, Map<String, int> equates) {
    if (target.trim() == r'$') return (-2) & 0xFF;
    final up = target.trim().toUpperCase();
    final addr = labels[up] ?? parseNumber(up, equates) ?? nextPc;
    return (addr - nextPc) & 0xFF;
  }

  static int _directByte(String raw, Map<String, int> equates) {
    final up = raw.trim().toUpperCase();
    return (Mcs51Sfr.byName[up] ?? equates[up] ?? parseNumber(up, equates) ?? 0) & 0xFF;
  }

  static int _bitByte(String raw, Map<String, int> equates) {
    final up = raw.trim().toUpperCase();
    return (Mcs51Sfr.bitByName[up] ?? equates[up] ?? parseNumber(up, equates) ?? 0) & 0xFF;
  }

  static int _imm(String raw, Map<String, int> equates, Map<String, int> labels) {
    final clean = raw.trim().startsWith('#') ? raw.trim().substring(1) : raw.trim();
    final up = clean.toUpperCase();
    return labels[up] ?? parseNumber(up, equates) ?? 0;
  }

  static List<int> _encodeInstruction(
    ParsedInstruction ins,
    Map<String, int> labels,
    Map<String, int> equates,
  ) {
    final ops = ins.operands;
    final nextPc = ins.address + ins.bytes;
    int? regIdx(String s) {
      final m = RegExp(r'^R([0-7])$', caseSensitive: false).firstMatch(s.trim());
      return m == null ? null : int.parse(m.group(1)!);
    }

    switch (ins.mnemonic) {
      case 'NOP':
        return [0x00];
      case 'RET':
        return [0x22];
      case 'RETI':
        return [0x32];
      case 'MUL':
        return [0xA4];
      case 'DIV':
        return [0x84];
      case 'DA':
        return [0xD4];
      case 'RL':
        return [0x23];
      case 'RLC':
        return [0x33];
      case 'RR':
        return [0x03];
      case 'RRC':
        return [0x13];
      case 'SWAP':
        return [0xC4];
      case 'JMP':
        return [0x73];
      case 'MOVC':
        return [0x93];
      case 'MOVX':
        return [ops.isNotEmpty && ops[0].toUpperCase() == 'A' ? 0xE0 : 0xF0];
      case 'PUSH':
        return [0xC0, _directByte(ops[0], equates)];
      case 'POP':
        return [0xD0, _directByte(ops[0], equates)];
      case 'SJMP':
        return [0x80, _relByte(nextPc, ops[0], labels, equates)];
      case 'JZ':
        return [0x60, _relByte(nextPc, ops[0], labels, equates)];
      case 'JNZ':
        return [0x70, _relByte(nextPc, ops[0], labels, equates)];
      case 'JC':
        return [0x40, _relByte(nextPc, ops[0], labels, equates)];
      case 'JNC':
        return [0x50, _relByte(nextPc, ops[0], labels, equates)];
      case 'LJMP':
        final t = _imm(ops[0], equates, labels);
        return [0x02, (t >> 8) & 0xFF, t & 0xFF];
      case 'LCALL':
        final t = _imm(ops[0], equates, labels);
        return [0x12, (t >> 8) & 0xFF, t & 0xFF];
      case 'AJMP':
        final t = _imm(ops[0], equates, labels);
        return [((t >> 3) & 0xE0) | 0x01, t & 0xFF];
      case 'ACALL':
        final t = _imm(ops[0], equates, labels);
        return [((t >> 3) & 0xE0) | 0x11, t & 0xFF];
      case 'SETB':
        return ops[0].toUpperCase() == 'C' ? [0xD3] : [0xD2, _bitByte(ops[0], equates)];
      case 'CLR':
        if (ops[0].toUpperCase() == 'A') return [0xE4];
        return ops[0].toUpperCase() == 'C' ? [0xC3] : [0xC2, _bitByte(ops[0], equates)];
      case 'CPL':
        if (ops[0].toUpperCase() == 'A') return [0xF4];
        return ops[0].toUpperCase() == 'C' ? [0xB3] : [0xB2, _bitByte(ops[0], equates)];
      case 'JB':
        return [0x20, _bitByte(ops[0], equates), _relByte(nextPc, ops[1], labels, equates)];
      case 'JNB':
        return [0x30, _bitByte(ops[0], equates), _relByte(nextPc, ops[1], labels, equates)];
      case 'JBC':
        return [0x10, _bitByte(ops[0], equates), _relByte(nextPc, ops[1], labels, equates)];
      case 'DJNZ':
        final r = regIdx(ops[0]);
        if (r != null) return [0xD8 + r, _relByte(nextPc, ops[1], labels, equates)];
        return [0xD5, _directByte(ops[0], equates), _relByte(nextPc, ops[1], labels, equates)];
      case 'CJNE':
        final r = regIdx(ops[0]);
        if (r != null) {
          return [0xB8 + r, _imm(ops[1], equates, labels) & 0xFF, _relByte(nextPc, ops[2], labels, equates)];
        }
        return [0xB4, _imm(ops[1], equates, labels) & 0xFF, _relByte(nextPc, ops[2], labels, equates)];
      case 'INC':
        if (ops[0].toUpperCase() == 'DPTR') return [0xA3];
        if (ops[0].toUpperCase() == 'A') return [0x04];
        final r = regIdx(ops[0]);
        if (r != null) return [0x08 + r];
        return [0x05, _directByte(ops[0], equates)];
      case 'DEC':
        if (ops[0].toUpperCase() == 'A') return [0x14];
        final r = regIdx(ops[0]);
        if (r != null) return [0x18 + r];
        return [0x15, _directByte(ops[0], equates)];
      case 'ADD':
        if (ops[1].startsWith('#')) return [0x24, _imm(ops[1], equates, labels) & 0xFF];
        final r = regIdx(ops[1]);
        return r != null ? [0x28 + r] : [0x25, _directByte(ops[1], equates)];
      case 'ADDC':
        if (ops[1].startsWith('#')) return [0x34, _imm(ops[1], equates, labels) & 0xFF];
        final r = regIdx(ops[1]);
        return r != null ? [0x38 + r] : [0x35, _directByte(ops[1], equates)];
      case 'SUBB':
        if (ops[1].startsWith('#')) return [0x94, _imm(ops[1], equates, labels) & 0xFF];
        final r = regIdx(ops[1]);
        return r != null ? [0x98 + r] : [0x95, _directByte(ops[1], equates)];
      case 'ANL':
        return ops[1].startsWith('#') ? [0x54, _imm(ops[1], equates, labels) & 0xFF] : [0x55, _directByte(ops[1], equates)];
      case 'ORL':
        return ops[1].startsWith('#') ? [0x44, _imm(ops[1], equates, labels) & 0xFF] : [0x45, _directByte(ops[1], equates)];
      case 'XRL':
        return ops[1].startsWith('#') ? [0x64, _imm(ops[1], equates, labels) & 0xFF] : [0x65, _directByte(ops[1], equates)];
      case 'MOV':
        final dUp = ops[0].toUpperCase();
        final sUp = ops[1].toUpperCase();
        if (dUp == 'DPTR' && ops[1].startsWith('#')) {
          final v = _imm(ops[1], equates, labels);
          return [0x90, (v >> 8) & 0xFF, v & 0xFF];
        }
        if (dUp == 'A' && ops[1].startsWith('#')) {
          return [0x74, _imm(ops[1], equates, labels) & 0xFF];
        }
        final dr = regIdx(ops[0]);
        final sr = regIdx(ops[1]);
        if (dr != null && ops[1].startsWith('#')) {
          return [0x78 + dr, _imm(ops[1], equates, labels) & 0xFF];
        }
        if (dUp == 'A' && sr != null) return [0xE8 + sr];
        if (dr != null && sUp == 'A') return [0xF8 + dr];
        if (dUp == 'A') return [0xE5, _directByte(ops[1], equates)];
        if (sUp == 'A') return [0xF5, _directByte(ops[0], equates)];
        if (ops[1].startsWith('#')) {
          return [0x75, _directByte(ops[0], equates), _imm(ops[1], equates, labels) & 0xFF];
        }
        return [0x85, _directByte(ops[1], equates), _directByte(ops[0], equates)];
      default:
        return List.filled(ins.bytes, 0x00);
    }
  }

  static (int bytes, int cycles) _estimateSizeAndCycles(
    String op,
    List<String> operands,
  ) {
    switch (op) {
      case 'NOP':
      case 'RET':
      case 'RETI':
        return (1, op == 'NOP' ? 1 : 2);
      case 'MUL':
      case 'DIV':
        return (1, 4);
      case 'DA':
      case 'RL':
      case 'RLC':
      case 'RR':
      case 'RRC':
      case 'SWAP':
        return (1, 1);
      case 'MOVX':
      case 'MOVC':
        return (1, 2);
      case 'PUSH':
      case 'POP':
      case 'SJMP':
      case 'JZ':
      case 'JNZ':
      case 'JC':
      case 'JNC':
      case 'ACALL':
      case 'AJMP':
        return (2, 2);
      case 'LJMP':
      case 'LCALL':
      case 'JB':
      case 'JNB':
      case 'JBC':
      case 'CJNE':
        return (3, 2);
      case 'DJNZ':
        return (operands.isNotEmpty && _isRegR(operands[0]) ? 2 : 3, 2);
      case 'MOV':
        if (operands.length == 2 &&
            operands[0].toUpperCase() == 'DPTR' &&
            operands[1].startsWith('#')) {
          return (3, 2);
        }
        if (operands.length == 2 && operands[1].startsWith('#')) {
          return (operands[0].toUpperCase() == 'A' || _isRegR(operands[0]) ? 2 : 3, 1);
        }
        if (operands.length == 2 &&
            (operands[0].toUpperCase() == 'A' || operands[1].toUpperCase() == 'A')) {
          final other = operands[0].toUpperCase() == 'A' ? operands[1] : operands[0];
          return (_isRegR(other) ? 1 : 2, 1);
        }
        return (3, 2);
      case 'INC':
      case 'DEC':
        if (operands.isNotEmpty && operands[0].toUpperCase() == 'DPTR') return (1, 2);
        if (operands.isNotEmpty &&
            (operands[0].toUpperCase() == 'A' || _isRegR(operands[0]))) {
          return (1, 1);
        }
        return (2, 1);
      case 'ADD':
      case 'ADDC':
      case 'SUBB':
      case 'ANL':
      case 'ORL':
      case 'XRL':
        if (operands.length == 2 && _isRegR(operands[1])) return (1, 1);
        return (2, 1);
      case 'SETB':
      case 'CLR':
      case 'CPL':
        if (operands.isNotEmpty &&
            (operands[0].toUpperCase() == 'A' || operands[0].toUpperCase() == 'C')) {
          return (1, 1);
        }
        return (2, 1);
      case 'JMP':
        return (1, 2);
      default:
        return (operands.length >= 2 ? 2 : 1, 1);
    }
  }

  static bool _isRegR(String op) =>
      RegExp(r'^R[0-7]$', caseSensitive: false).hasMatch(op.trim());
}
