import 'package:equatable/equatable.dart';

class IntelHexParseResult extends Equatable {
  const IntelHexParseResult({
    required this.memory,
    required this.errors,
    required this.recordCount,
  });

  final Map<int, int> memory;
  final List<String> errors;
  final int recordCount;

  bool get isValid => errors.isEmpty;

  @override
  List<Object?> get props => [memory, errors, recordCount];
}

/// Pure-Dart Intel HEX (`I8HEX`) serializer and validating parser.
/// Supports Data (`00`) and End-of-File (`01`) records with two's-complement checksums.
class Mcs51IntelHex {
  const Mcs51IntelHex._();

  static String _hex2(int v) =>
      (v & 0xFF).toRadixString(16).toUpperCase().padLeft(2, '0');
  static String _hex4(int v) =>
      (v & 0xFFFF).toRadixString(16).toUpperCase().padLeft(4, '0');

  /// Serializes sparse `address -> byte` memory into standard 16-byte Intel HEX records.
  static String encode(Map<int, int> memory, {int bytesPerRecord = 16}) {
    final out = StringBuffer();
    final sorted = memory.keys.toList()..sort();
    var i = 0;
    while (i < sorted.length) {
      final startAddr = sorted[i] & 0xFFFF;
      final chunk = <int>[memory[sorted[i]]! & 0xFF];
      i++;
      while (i < sorted.length &&
          chunk.length < bytesPerRecord &&
          (sorted[i] & 0xFFFF) == startAddr + chunk.length) {
        chunk.add(memory[sorted[i]]! & 0xFF);
        i++;
      }
      var sum = chunk.length + ((startAddr >> 8) & 0xFF) + (startAddr & 0xFF);
      for (final b in chunk) {
        sum += b;
      }
      final checksum = ((~sum) + 1) & 0xFF;
      out.write(':${_hex2(chunk.length)}${_hex4(startAddr)}00');
      for (final b in chunk) {
        out.write(_hex2(b));
      }
      out.writeln(_hex2(checksum));
    }
    out.write(':00000001FF');
    return out.toString();
  }

  /// Parses & checksum-validates an Intel HEX string into sparse `address -> byte`.
  static IntelHexParseResult decode(String source) {
    final memory = <int, int>{};
    final errors = <String>[];
    var records = 0;
    final lines = source.split(RegExp(r'\r?\n'));
    var sawEof = false;

    for (var idx = 0; idx < lines.length; idx++) {
      final lineNum = idx + 1;
      final line = lines[idx].trim();
      if (line.isEmpty) continue;
      if (!line.startsWith(':')) {
        errors.add('Line $lineNum: Missing leading ":"');
        continue;
      }
      final hex = line.substring(1);
      if (hex.length < 10 || hex.length.isOdd) {
        errors.add('Line $lineNum: Invalid record length');
        continue;
      }
      final bytes = <int>[];
      var badHex = false;
      for (var p = 0; p < hex.length; p += 2) {
        final v = int.tryParse(hex.substring(p, p + 2), radix: 16);
        if (v == null) {
          errors.add('Line $lineNum: Invalid hex characters');
          badHex = true;
          break;
        }
        bytes.add(v);
      }
      if (badHex) continue;

      final count = bytes[0];
      final addr = (bytes[1] << 8) | bytes[2];
      final recType = bytes[3];
      if (bytes.length != count + 5) {
        errors.add('Line $lineNum: Byte count mismatch (expected $count)');
        continue;
      }
      final sum = bytes.fold<int>(0, (a, b) => a + b) & 0xFF;
      if (sum != 0) {
        errors.add('Line $lineNum: Checksum mismatch (sum=0x${_hex2(sum)})');
        continue;
      }

      records++;
      if (recType == 0x00) {
        for (var j = 0; j < count; j++) {
          memory[(addr + j) & 0xFFFF] = bytes[4 + j];
        }
      } else if (recType == 0x01) {
        sawEof = true;
        break;
      }
    }

    if (!sawEof && errors.isEmpty) {
      errors.add('Missing EOF record (:00000001FF)');
    }

    return IntelHexParseResult(
      memory: memory,
      errors: errors,
      recordCount: records,
    );
  }
}
