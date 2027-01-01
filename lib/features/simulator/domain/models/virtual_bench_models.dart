import 'package:equatable/equatable.dart';

/// Pure-Dart HD44780 16×2 character LCD state machine supporting both
/// 8-bit and 4-bit nibble interfacing (`RS`, `RW`, `EN` falling-edge strobe).
class Hd44780Lcd {
  Hd44780Lcd({this.fourBitMode = false}) {
    reset();
  }

  bool fourBitMode;
  int _prevEn = 0;
  bool _expectLowNibble = false;
  int _highNibble = 0;

  /// 32 visible character slots: 0..15 = line 1, 16..31 = line 2.
  final List<int> _line1 = List.filled(16, 0x20);
  final List<int> _line2 = List.filled(16, 0x20);
  int cursorAddr = 0; // DDRAM addr (0x00..0x0F line 1, 0x40..0x4F line 2)
  bool displayOn = true;
  bool initialized = false;
  int commandCount = 0;

  String get row1 => String.fromCharCodes(_line1.map(_safeAscii));
  String get row2 => String.fromCharCodes(_line2.map(_safeAscii));

  static int _safeAscii(int code) => (code >= 32 && code < 127) ? code : 0x20;

  void reset() {
    _prevEn = 0;
    _expectLowNibble = false;
    _highNibble = 0;
    _line1.fillRange(0, 16, 0x20);
    _line2.fillRange(0, 16, 0x20);
    cursorAddr = 0;
    displayOn = true;
    initialized = false;
    commandCount = 0;
  }

  /// Processes a port bus update with `RS` (0=cmd, 1=data), `RW`, `EN` strobe, and 8-bit `data`.
  void updatePins({
    required int rs,
    required int rw,
    required int en,
    required int data,
  }) {
    // HD44780 latches on falling edge of EN when RW=0 (write)
    final fallingEdge = _prevEn == 1 && en == 0;
    _prevEn = en & 1;
    if (!fallingEdge || (rw & 1) == 1) return;

    int byteVal;
    if (fourBitMode) {
      final nibble = (data >> 4) & 0x0F;
      if (!_expectLowNibble) {
        _highNibble = nibble;
        _expectLowNibble = true;
        return;
      }
      byteVal = (_highNibble << 4) | nibble;
      _expectLowNibble = false;
    } else {
      byteVal = data & 0xFF;
    }

    if ((rs & 1) == 0) {
      _handleCommand(byteVal);
    } else {
      _writeChar(byteVal);
    }
  }

  void writeString(String text, {int row = 0, int col = 0}) {
    cursorAddr = (row == 0 ? 0x00 : 0x40) + col.clamp(0, 15);
    for (final c in text.codeUnits) {
      _writeChar(c);
    }
  }

  void _handleCommand(int cmd) {
    commandCount++;
    if (cmd == 0x01) {
      _line1.fillRange(0, 16, 0x20);
      _line2.fillRange(0, 16, 0x20);
      cursorAddr = 0;
    } else if (cmd == 0x02) {
      cursorAddr = 0;
    } else if ((cmd & 0xF8) == 0x08) {
      displayOn = (cmd & 0x04) != 0;
    } else if ((cmd & 0xF0) == 0x20 || (cmd & 0xF0) == 0x30) {
      fourBitMode = (cmd & 0x10) == 0;
      initialized = true;
    } else if ((cmd & 0x80) != 0) {
      cursorAddr = cmd & 0x7F;
    }
  }

  void _writeChar(int byteVal) {
    if (cursorAddr >= 0x00 && cursorAddr < 0x10) {
      _line1[cursorAddr] = byteVal & 0xFF;
      cursorAddr = (cursorAddr + 1).clamp(0, 0x0F);
    } else if (cursorAddr >= 0x40 && cursorAddr < 0x50) {
      _line2[cursorAddr - 0x40] = byteVal & 0xFF;
      cursorAddr = (cursorAddr + 1).clamp(0x40, 0x4F);
    }
  }
}

/// 7-segment display decoder supporting Common-Cathode & Common-Anode wiring.
class SevenSegDecoder {
  const SevenSegDecoder._();

  static const Map<int, String> _hexByPattern = {
    0x3F: '0', 0x06: '1', 0x5B: '2', 0x4F: '3',
    0x66: '4', 0x6D: '5', 0x7D: '6', 0x07: '7',
    0x7F: '8', 0x6F: '9', 0x77: 'A', 0x7C: 'b',
    0x39: 'C', 0x5E: 'd', 0x79: 'E', 0x71: 'F',
  };

  /// Returns active-high segment bitmask (`bit0=a .. bit6=g, bit7=dp`).
  static int activeMask(int portValue, {required bool commonAnode}) =>
      (commonAnode ? (~portValue) : portValue) & 0xFF;

  static String decodeGlyph(int portValue, {required bool commonAnode}) {
    final mask = activeMask(portValue, commonAnode: commonAnode) & 0x7F;
    return _hexByPattern[mask] ?? (mask == 0 ? ' ' : '·');
  }
}

/// 4×4 matrix keypad returning the active-LOW port nibble when scanned.
class Keypad4x4 {
  const Keypad4x4._();

  static const List<List<String>> labels = [
    ['1', '2', '3', 'A'],
    ['4', '5', '6', 'B'],
    ['7', '8', '9', 'C'],
    ['*', '0', '#', 'D'],
  ];

  /// Computes port readback given written row outputs (bits 0..3) and pressed `(row, col)`.
  static int applyKeyToPort({
    required int portLatch,
    required (int row, int col)? pressedKey,
  }) {
    if (pressedKey == null) return portLatch & 0xFF;
    final (r, c) = pressedKey;
    final rowDrivenLow = ((portLatch >> r) & 1) == 0;
    if (!rowDrivenLow) return portLatch & 0xFF;
    // Pull matching column bit (bits 4..7) LOW.
    return (portLatch & ~(1 << (4 + c))) & 0xFF;
  }
}

class StepperMotorState extends Equatable {
  const StepperMotorState({
    required this.angleDeg,
    required this.activeCoils,
    required this.stepCount,
    required this.faultMessage,
  });

  final double angleDeg;
  final int activeCoils; // lower 4 bits
  final int stepCount;
  final String? faultMessage;

  static const List<int> _fullStepOrder = [0x01, 0x02, 0x04, 0x08];
  static const List<int> _halfStepOrder = [0x01, 0x03, 0x02, 0x06, 0x04, 0x0C, 0x08, 0x09];

  static StepperMotorState update(StepperMotorState prev, int portNibble) {
    final coils = portNibble & 0x0F;
    // Ignore 8051 hardware reset state (P2=0xFF) before a stepper sequence begins.
    if (coils == 0 || coils == prev.activeCoils) return prev;
    if (coils == 0x0F && prev.activeCoils == 0 && prev.stepCount == 0) {
      return prev;
    }
    if ((coils & 0x05) == 0x05 || (coils & 0x0A) == 0x0A) {
      return StepperMotorState(
        angleDeg: prev.angleDeg,
        activeCoils: coils,
        stepCount: prev.stepCount,
        faultMessage: 'Opposing stator coils energized (0x${coils.toRadixString(16).toUpperCase()})!',
      );
    }
    final prevHalf = _halfStepOrder.indexOf(prev.activeCoils);
    final nextHalf = _halfStepOrder.indexOf(coils);
    double delta = 0;
    if (prevHalf != -1 && nextHalf != -1) {
      final diff = (nextHalf - prevHalf + 8) % 8;
      if (diff == 1 || diff == 2) delta = diff * 7.5;
      if (diff == 7 || diff == 6) delta = -(8 - diff) * 7.5;
    } else if (_fullStepOrder.contains(coils)) {
      delta = 15.0;
    }
    return StepperMotorState(
      angleDeg: (prev.angleDeg + delta) % 360,
      activeCoils: coils,
      stepCount: prev.stepCount + (delta == 0 ? 0 : 1),
      faultMessage: null,
    );
  }

  @override
  List<Object?> get props => [angleDeg, activeCoils, stepCount, faultMessage];
}
