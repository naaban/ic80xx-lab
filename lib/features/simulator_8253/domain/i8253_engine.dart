import 'package:equatable/equatable.dart';

/// Pure-Dart Intel 8253 / 8254 Programmable Interval Timer (PIT) model.
class I8253ModeInfo {
  const I8253ModeInfo({
    required this.mode,
    required this.name,
    required this.summary,
    required this.gateNote,
  });

  final int mode;
  final String name;
  final String summary;
  final String gateNote;
}

class I8253ControlDecoded extends Equatable {
  const I8253ControlDecoded({
    required this.raw,
    required this.counterSelect,
    required this.rwMode,
    required this.mode,
    required this.bcd,
    this.warning,
  });

  final int raw;
  final int counterSelect; // 0..2 (3 = illegal on 8253 / read-back on 8254)
  final int rwMode; // 0=latch, 1=LSB, 2=MSB, 3=LSB+MSB
  final int mode; // 0..5 (6->2, 7->3 per Intel datasheet)
  final bool bcd;
  final String? warning;

  String get rwLabel => switch (rwMode) {
        0 => 'Counter Latch Cmd',
        1 => 'LSB Only',
        2 => 'MSB Only',
        _ => 'LSB then MSB',
      };

  @override
  List<Object?> get props => [raw, counterSelect, rwMode, mode, bcd, warning];
}

class I8253Engine {
  const I8253Engine._();

  static const List<I8253ModeInfo> modes = [
    I8253ModeInfo(
      mode: 0,
      name: 'Mode 0 — Interrupt on Terminal Count',
      summary: 'OUT goes LOW on CW write and stays LOW until count reaches 0, then latches HIGH.',
      gateNote: 'GATE=1 enables counting; GATE=0 pauses count.',
    ),
    I8253ModeInfo(
      mode: 1,
      name: 'Mode 1 — Hardware Retriggerable One-Shot',
      summary: 'Rising edge on GATE loads N and drives OUT LOW for exactly N clock cycles.',
      gateNote: 'GATE rising edge triggers / retriggers pulse.',
    ),
    I8253ModeInfo(
      mode: 2,
      name: 'Mode 2 — Rate Generator (Divide-by-N)',
      summary: 'OUT stays HIGH for N−1 cycles, then pulses LOW for 1 CLK cycle; auto-reloads.',
      gateNote: 'N=1 is ILLEGAL in Mode 2! GATE=0 forces OUT HIGH.',
    ),
    I8253ModeInfo(
      mode: 3,
      name: 'Mode 3 — Square Wave Generator',
      summary: 'Auto-reloading 50% duty cycle for even N; (N+1)/2 HIGH and (N−1)/2 LOW for odd N.',
      gateNote: 'N=1 is ILLEGAL in Mode 3! GATE=0 forces OUT HIGH.',
    ),
    I8253ModeInfo(
      mode: 4,
      name: 'Mode 4 — Software Triggered Strobe',
      summary: 'OUT stays HIGH while counting down N cycles, then emits a single 1-CLK LOW strobe.',
      gateNote: 'Reloading count restarts the strobe delay.',
    ),
    I8253ModeInfo(
      mode: 5,
      name: 'Mode 5 — Hardware Triggered Strobe',
      summary: 'Triggered by GATE rising edge; counts N cycles then emits a 1-CLK LOW strobe.',
      gateNote: 'Retriggerable on every rising edge of GATE.',
    ),
  ];

  /// Builds an 8253/8254 Control Word byte.
  static int buildControlWord({
    required int counterSelect, // 0..3
    required int rwMode, // 0..3
    required int mode, // 0..5
    required bool bcd,
  }) {
    final sc = counterSelect.clamp(0, 3);
    final rw = rwMode.clamp(0, 3);
    final m = mode.clamp(0, 7);
    return (sc << 6) | (rw << 4) | (m << 1) | (bcd ? 1 : 0);
  }

  /// Decodes a Control Word byte with Intel 8253/8254 datasheet rules.
  static I8253ControlDecoded decodeControlWord(int rawByte) {
    final b = rawByte & 0xFF;
    final sc = (b >> 6) & 0x03;
    final rw = (b >> 4) & 0x03;
    var m = (b >> 1) & 0x07;
    String? warn;
    if (m == 6) {
      m = 2;
      warn = 'M2:M1:M0 = 110 aliases to Mode 2 (Rate Generator) on 8253/8254.';
    } else if (m == 7) {
      m = 3;
      warn = 'M2:M1:M0 = 111 aliases to Mode 3 (Square Wave) on 8253/8254.';
    }
    if (sc == 3) {
      warn = 'SC=11 is ILLEGAL on Intel 8253 (8254 uses SC=11 for Read-Back command).';
    }
    final bcd = (b & 1) == 1;
    return I8253ControlDecoded(
      raw: b,
      counterSelect: sc,
      rwMode: rw,
      mode: m,
      bcd: bcd,
      warning: warn,
    );
  }

  /// Effective divisor (`0` means `65536` in binary or `10000` in BCD!).
  static int effectiveCount(int loadValue, {required bool bcd}) {
    if (bcd) {
      final clamped = loadValue.clamp(0, 9999);
      return clamped == 0 ? 10000 : clamped;
    }
    final v = loadValue & 0xFFFF;
    return v == 0 ? 65536 : v;
  }

  /// Computes output frequency in Hz for periodic modes (Mode 2 / Mode 3).
  static double outputFrequencyHz({
    required double clkHz,
    required int loadValue,
    required bool bcd,
  }) {
    if (clkHz <= 0) return 0;
    return clkHz / effectiveCount(loadValue, bcd: bcd);
  }

  /// High/Low cycle counts per period for Mode 3 (odd N produces (N+1)/2 HIGH, (N-1)/2 LOW).
  static ({int highCycles, int lowCycles, double dutyPct}) mode3Duty(int n) {
    final eff = n < 2 ? 2 : n;
    final high = (eff + 1) ~/ 2;
    final low = eff ~/ 2;
    return (highCycles: high, lowCycles: low, dutyPct: (high / eff) * 100.0);
  }

  /// Generates 16 digital OUT samples (`0` or `1`) for waveform visualization.
  static List<int> simulateWaveform({
    required int mode,
    required int countN,
    int samples = 16,
  }) {
    final n = countN < 2 ? 2 : countN.clamp(2, 16);
    final out = <int>[];
    switch (mode) {
      case 0:
        for (var t = 0; t < samples; t++) {
          out.add(t < n ? 0 : 1);
        }
        break;
      case 1: // One-shot triggered at t=1
        for (var t = 0; t < samples; t++) {
          out.add((t >= 1 && t < 1 + n) ? 0 : 1);
        }
        break;
      case 2: // Rate generator: 1-CLK LOW pulse every n cycles
        for (var t = 0; t < samples; t++) {
          out.add(((t + 1) % n) == 0 ? 0 : 1);
        }
        break;
      case 3: // Square wave: ceil(n/2) HIGH, floor(n/2) LOW
        final high = (n + 1) ~/ 2;
        for (var t = 0; t < samples; t++) {
          out.add((t % n) < high ? 1 : 0);
        }
        break;
      case 4: // Software triggered strobe at t = n
        for (var t = 0; t < samples; t++) {
          out.add(t == n ? 0 : 1);
        }
        break;
      default: // Mode 5: Hardware strobe triggered at t=1 -> LOW at t=1+n
        for (var t = 0; t < samples; t++) {
          out.add(t == (1 + n) ? 0 : 1);
        }
        break;
    }
    return out;
  }
}
