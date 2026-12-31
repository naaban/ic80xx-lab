import 'package:equatable/equatable.dart';

class UartBaudResult extends Equatable {
  const UartBaudResult({
    required this.crystalHz,
    required this.targetBaud,
    required this.smod,
    required this.th1Reload,
    required this.actualBaud,
    required this.errorPercent,
  });

  final double crystalHz;
  final int targetBaud;
  final bool smod;
  final int th1Reload; // 0..255
  final double actualBaud;
  final double errorPercent;

  bool get isFramingSafe => errorPercent.abs() <= 2.0;

  double get bitTimeUs => actualBaud > 0 ? 1e6 / actualBaud : 0;

  @override
  List<Object?> get props =>
      [crystalHz, targetBaud, smod, th1Reload, actualBaud, errorPercent];
}

class UartFrameBit extends Equatable {
  const UartFrameBit({required this.label, required this.level});

  final String label;
  final int level; // 0 or 1

  @override
  List<Object?> get props => [label, level];
}

class Mcs51UartEngine {
  const Mcs51UartEngine._();

  static const List<int> standardBauds = [
    1200,
    2400,
    4800,
    9600,
    19200,
    38400,
    57600,
  ];

  static const List<double> commonCrystalsHz = [
    11059200,
    12000000,
    16000000,
    22118400,
    24000000,
  ];

  /// Timer 1 Mode 2 auto-reload baud calculation for UART Mode 1/3:
  /// Baud = (2^SMOD / 32) * (f_osc / (12 * (256 - TH1)))
  static UartBaudResult solveMode1({
    required double crystalHz,
    required int targetBaud,
    bool smod = false,
  }) {
    final safeCrystal = crystalHz <= 0 ? 11059200.0 : crystalHz;
    final safeBaud = targetBaud <= 0 ? 9600 : targetBaud;
    final k = smod ? 2.0 : 1.0;
    final timerClock = safeCrystal / 12.0;
    final idealDiv = (k / 32.0) * (timerClock / safeBaud);
    final div = idealDiv.round().clamp(1, 256);
    final th1 = (256 - div).clamp(0, 255);
    final actual = (k / 32.0) * (timerClock / (256 - th1));
    final errPct = ((actual - safeBaud) / safeBaud) * 100.0;
    return UartBaudResult(
      crystalHz: safeCrystal,
      targetBaud: safeBaud,
      smod: smod,
      th1Reload: th1,
      actualBaud: actual,
      errorPercent: errPct,
    );
  }

  /// Builds UART frame bits (LSB-first) for Mode 1 (8N1) or Mode 2/3 (9-bit).
  static List<UartFrameBit> buildFrame(
    int byte, {
    int mode = 1,
    int ninthBit = 0,
  }) {
    final b = byte & 0xFF;
    final bits = <UartFrameBit>[
      const UartFrameBit(label: 'IDLE', level: 1),
      const UartFrameBit(label: 'START', level: 0),
    ];
    for (var i = 0; i < 8; i++) {
      bits.add(UartFrameBit(label: 'D$i', level: (b >> i) & 1));
    }
    if (mode == 2 || mode == 3) {
      bits.add(UartFrameBit(label: 'TB8', level: ninthBit & 1));
    }
    bits.add(const UartFrameBit(label: 'STOP', level: 1));
    return bits;
  }

  static List<UartBaudResult> compareCrystals({
    required int targetBaud,
    bool smod = false,
  }) =>
      commonCrystalsHz
          .map(
            (c) => solveMode1(
              crystalHz: c,
              targetBaud: targetBaud,
              smod: smod,
            ),
          )
          .toList();
}
