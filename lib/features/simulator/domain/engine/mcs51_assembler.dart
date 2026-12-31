import '../models/ic80xx_models.dart';

/// Pure-Dart two-pass subset MCS-51 assembler producing structured
/// instructions, labels, equates, data bytes (`DB`), and line-accurate errors.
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

    // Pass 1: parse labels, ORG, EQU, DB, and collect instructions.
    for (var i = 0; i < lines.length; i++) {
      final lineNum = i + 1;
      final commentStripped = lines[i].split(';').first.trim();
      if (commentStripped.isEmpty) continue;

      var working = commentStripped;

      // EQU directive: NAME EQU VALUE
      final equMatch =
          RegExp(r'^([A-Za-z_][A-Za-z0-9_]*)\s+EQU\s+(.+)$', caseSensitive: false)
              .firstMatch(working);
      if (equMatch != null) {
        final name = equMatch.group(1)!.toUpperCase();
        final val = parseNumber(equMatch.group(2)!, equates);
        if (val == null) {
          errors.add(AsmLineError(lineNum, 'Invalid EQU value: ${equMatch.group(2)}'));
        } else {
          equates[name] = val;
        }
        continue;
      }

      // Label prefix: LABEL:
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

      if (op == 'END') {
        break;
      }

      if (op == 'ORG') {
        final addr = parseNumber(rest, equates);
        if (addr == null || addr < 0 || addr > 0xFFFF) {
          errors.add(AsmLineError(lineNum, 'Invalid ORG address: $rest'));
        } else {
          currentAddr = addr;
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

    return AssemblyProgram(
      instructions: instructions,
      labels: labels,
      equates: equates,
      dataTable: dataTable,
      errors: errors,
    );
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
          return (2, 1);
        }
        return (1, 1);
      case 'INC':
      case 'DEC':
        if (operands.isNotEmpty && operands[0].toUpperCase() == 'DPTR') {
          return (1, 2);
        }
        return (1, 1);
      case 'JMP':
        return (1, 2);
      default:
        return (operands.length >= 2 ? 2 : 1, 1);
    }
  }

  static bool _isRegR(String op) =>
      RegExp(r'^R[0-7]$', caseSensitive: false).hasMatch(op.trim());
}
