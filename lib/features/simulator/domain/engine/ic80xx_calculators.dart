import 'dart:math' as math;
import 'package:equatable/equatable.dart';

class DelayLoopResult extends Equatable {
  const DelayLoopResult({
    required this.r2,
    required this.r3,
    required this.machineCycles,
    required this.actualMs,
    required this.errorPercent,
    required this.asmSnippet,
  });

  final int r2;
  final int r3;
  final int machineCycles;
  final double actualMs;
  final double errorPercent;
  final String asmSnippet;

  @override
  List<Object?> get props => [r2, r3, machineCycles, actualMs, errorPercent];
}

class TimerReloadResult extends Equatable {
  const TimerReloadResult({
    required this.mode,
    required this.maxTicks,
    required this.neededTicks,
    required this.reloadValue,
    required this.th,
    required this.tl,
    required this.actualUs,
    required this.exceedsSingleOverflow,
  });

  final int mode;
  final int maxTicks;
  final int neededTicks;
  final int reloadValue;
  final int th;
  final int tl;
  final double actualUs;
  final bool exceedsSingleOverflow;

  String get thHex => th.toRadixString(16).toUpperCase().padLeft(2, '0');
  String get tlHex => tl.toRadixString(16).toUpperCase().padLeft(2, '0');

  @override
  List<Object?> get props =>
      [mode, maxTicks, neededTicks, reloadValue, th, tl, exceedsSingleOverflow];
}

class RcResetResult extends Equatable {
  const RcResetResult({
    required this.tauMs,
    required this.pulseMsAboveThreshold,
    required this.machineCycleUs,
    required this.meetsMinimumPulse,
    required this.loadCapPf,
  });

  final double tauMs;
  final double pulseMsAboveThreshold;
  final double machineCycleUs;
  final bool meetsMinimumPulse;
  final double loadCapPf;

  @override
  List<Object?> get props =>
      [tauMs, pulseMsAboveThreshold, meetsMinimumPulse, loadCapPf];
}

class LedBudgetResult extends Equatable {
  const LedBudgetResult({
    required this.idealResistorOhm,
    required this.e12ResistorOhm,
    required this.actualCurrentMa,
    required this.totalPackageCurrentMa,
    required this.perPinWarning,
    required this.packageWarning,
  });

  final double idealResistorOhm;
  final int e12ResistorOhm;
  final double actualCurrentMa;
  final double totalPackageCurrentMa;
  final bool perPinWarning;
  final bool packageWarning;

  @override
  List<Object?> get props => [
        e12ResistorOhm,
        actualCurrentMa,
        totalPackageCurrentMa,
        perPinWarning,
        packageWarning,
      ];
}

class BitAddressInfo extends Equatable {
  const BitAddressInfo({
    required this.inputByte,
    required this.isBitAddressableByte,
    required this.bitAddresses,
    required this.note,
  });

  final int inputByte;
  final bool isBitAddressableByte;
  final List<int> bitAddresses;
  final String note;

  @override
  List<Object?> get props =>
      [inputByte, isBitAddressableByte, bitAddresses, note];
}

class Ic80xxCalculators {
  const Ic80xxCalculators._();

  static const List<int> _e12 = [10, 12, 15, 18, 22, 27, 33, 39, 47, 56, 68, 82];

  static int nearestE12(double ohms) {
    if (ohms <= 0) return 100;
    final exp = (math.log(ohms) / math.ln10).floor() - 1;
    var best = 100;
    var bestDiff = double.infinity;
    for (var d = exp - 1; d <= exp + 2; d++) {
      final mult = math.pow(10, d).toDouble();
      for (final base in _e12) {
        final cand = (base * mult).round();
        if (cand < 1) continue;
        final diff = (cand - ohms).abs();
        if (diff < bestDiff) {
          bestDiff = diff;
          best = cand;
        }
      }
    }
    return best;
  }

  /// Generates a 2-nested `DJNZ` delay routine:
  /// Outer: MOV R2, #r2 (1 MC) + r2 * (MOV R3, #r3 (1 MC) + r3*2 MC + DJNZ R2 (2 MC))
  static DelayLoopResult solveDelayLoop({
    required double crystalHz,
    required double targetMs,
  }) {
    final safeF = crystalHz <= 0 ? 11059200.0 : crystalHz;
    final safeTargetMs = targetMs.clamp(0.01, 5000.0).toDouble();
    final mcUs = (12.0 / safeF) * 1e6;
    final targetMc = (safeTargetMs * 1000.0) / mcUs;

    var bestR2 = 1;
    var bestR3 = 1;
    var bestMc = 0;
    var bestErr = double.infinity;

    for (var r2 = 1; r2 <= 255; r2++) {
      final estR3 = ((targetMc - 1) / r2 - 3) / 2.0;
      final r3 = estR3.round().clamp(1, 255);
      final mc = 1 + r2 * (3 + 2 * r3);
      final err = (mc - targetMc).abs();
      if (err < bestErr) {
        bestErr = err;
        bestR2 = r2;
        bestR3 = r3;
        bestMc = mc;
      }
    }

    final actualMs = (bestMc * mcUs) / 1000.0;
    final errPct = ((actualMs - safeTargetMs) / safeTargetMs) * 100.0;
    final asm = [
      'DELAY:',
      '    MOV R2, #$bestR2        ; outer loop',
      'D1: MOV R3, #$bestR3        ; inner loop',
      'D2: DJNZ R3, D2',
      '    DJNZ R2, D1',
      '    RET',
    ].join('\n');

    return DelayLoopResult(
      r2: bestR2,
      r3: bestR3,
      machineCycles: bestMc,
      actualMs: actualMs,
      errorPercent: errPct,
      asmSnippet: asm,
    );
  }

  static TimerReloadResult solveTimerReload({
    required double crystalHz,
    required double targetUs,
    required int mode, // 0, 1, or 2
  }) {
    final safeF = crystalHz <= 0 ? 11059200.0 : crystalHz;
    final safeUs = targetUs <= 0 ? 1000.0 : targetUs;
    final mcUs = (12.0 / safeF) * 1e6;
    final maxTicks = mode == 0 ? 8192 : (mode == 2 ? 256 : 65536);
    final rawTicks = (safeUs / mcUs).round().clamp(1, 10000000);
    final exceeds = rawTicks > maxTicks;
    final usedTicks = rawTicks.clamp(1, maxTicks);
    final reload = maxTicks - usedTicks;

    int th;
    int tl;
    if (mode == 0) {
      th = (reload >> 5) & 0xFF;
      tl = reload & 0x1F;
    } else if (mode == 2) {
      th = reload & 0xFF;
      tl = reload & 0xFF;
    } else {
      th = (reload >> 8) & 0xFF;
      tl = reload & 0xFF;
    }

    return TimerReloadResult(
      mode: mode,
      maxTicks: maxTicks,
      neededTicks: rawTicks,
      reloadValue: reload,
      th: th,
      tl: tl,
      actualUs: usedTicks * mcUs,
      exceedsSingleOverflow: exceeds,
    );
  }

  /// Active-HIGH 8051 RC reset: pin stays above V_IH (~0.7*VCC) for ~0.35*RC
  /// (needs >= 2 machine cycles while oscillator is stable; practical >= 10 ms).
  static RcResetResult solveResetAndCrystal({
    required double crystalHz,
    required double resistorOhm,
    required double capacitorUf,
    required double c1Pf,
    required double c2Pf,
    double cStrayPf = 5.0,
  }) {
    final safeF = crystalHz <= 0 ? 11059200.0 : crystalHz;
    final safeR = resistorOhm <= 0 ? 10000.0 : resistorOhm;
    final safeC = capacitorUf <= 0 ? 10.0 : capacitorUf;
    final tauMs = safeR * (safeC * 1e-6) * 1000.0;
    final pulseMs = 0.357 * tauMs; // -ln(0.7) * RC
    final mcUs = (12.0 / safeF) * 1e6;
    final loadCapPf = (c1Pf > 0 && c2Pf > 0)
        ? (c1Pf * c2Pf) / (c1Pf + c2Pf) + cStrayPf
        : cStrayPf;
    return RcResetResult(
      tauMs: tauMs,
      pulseMsAboveThreshold: pulseMs,
      machineCycleUs: mcUs,
      meetsMinimumPulse: pulseMs >= (2 * mcUs / 1000.0) && pulseMs >= 2.0,
      loadCapPf: loadCapPf,
    );
  }

  /// Classic AT89C51 limits: ~10 mA typical safe sink per pin, ~71 mA total I_OL package budget.
  static LedBudgetResult solveLedBudget({
    required double vcc,
    required double ledVf,
    required double targetMa,
    required int activeLedCount,
  }) {
    final headroom = math.max(0.1, vcc - ledVf);
    final safeMa = targetMa.clamp(0.5, 40.0).toDouble();
    final idealR = headroom / (safeMa / 1000.0);
    final e12 = nearestE12(idealR);
    final actualMa = (headroom / e12) * 1000.0;
    final totalMa = actualMa * activeLedCount.clamp(1, 32);
    return LedBudgetResult(
      idealResistorOhm: idealR,
      e12ResistorOhm: e12,
      actualCurrentMa: actualMa,
      totalPackageCurrentMa: totalMa,
      perPinWarning: actualMa > 15.0,
      packageWarning: totalMa > 71.0,
    );
  }

  /// Maps an 8051 byte address to its 8 bit addresses if bit-addressable.
  static BitAddressInfo inspectBitAddress(int byteAddr) {
    final b = byteAddr & 0xFF;
    if (b >= 0x20 && b <= 0x2F) {
      final baseBit = (b - 0x20) * 8;
      return BitAddressInfo(
        inputByte: b,
        isBitAddressableByte: true,
        bitAddresses: List.generate(8, (i) => baseBit + i),
        note: 'Internal RAM bit-addressable area (20H–2FH). Supports SETB/CLR/JB/JNB.',
      );
    }
    if (b >= 0x80 && b % 8 == 0) {
      return BitAddressInfo(
        inputByte: b,
        isBitAddressableByte: true,
        bitAddresses: List.generate(8, (i) => b + i),
        note: 'Bit-addressable SFR (address divisible by 8, e.g., P0=80H, TCON=88H, PSW=D0H).',
      );
    }
    return BitAddressInfo(
      inputByte: b,
      isBitAddressableByte: false,
      bitAddresses: const [],
      note: b < 0x80
          ? 'General-purpose RAM / register bank (byte-only; not bit-addressable).'
          : 'SFR address is not divisible by 8 — must use byte-wide ANL/ORL/XRL masks.',
    );
  }
}
