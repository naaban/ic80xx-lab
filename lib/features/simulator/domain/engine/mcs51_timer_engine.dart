import 'package:equatable/equatable.dart';

class TimerState extends Equatable {
  const TimerState({
    required this.timerIndex,
    required this.mode,
    required this.gate,
    required this.isCounter,
    required this.runFlag,
    required this.intPinHigh,
    required this.th,
    required this.tl,
    required this.overflowFlag,
    required this.overflowCount,
    required this.crystalHz,
  });

  final int timerIndex; // 0 or 1
  final int mode; // 0..3
  final bool gate;
  final bool isCounter;
  final bool runFlag;
  final bool intPinHigh;
  final int th;
  final int tl;
  final bool overflowFlag;
  final int overflowCount;
  final double crystalHz;

  bool get isGatedBlocked => gate && !intPinHigh;
  bool get isEffectivelyRunning => runFlag && !isGatedBlocked;

  int get maxCount {
    switch (mode) {
      case 0:
        return 8192; // 13-bit (TH 8-bit + TL 5-bit)
      case 1:
        return 65536; // 16-bit
      case 2:
        return 256; // 8-bit auto-reload (TL reloaded from TH)
      default:
        return 256; // Mode 3 split 8-bit
    }
  }

  int get currentCount {
    switch (mode) {
      case 0:
        return ((th & 0xFF) << 5) | (tl & 0x1F);
      case 1:
        return ((th & 0xFF) << 8) | (tl & 0xFF);
      default:
        return tl & 0xFF;
    }
  }

  int get reloadCount {
    switch (mode) {
      case 0:
        return ((th & 0xFF) << 5) | (tl & 0x1F);
      case 1:
        return ((th & 0xFF) << 8) | (tl & 0xFF);
      default:
        return th & 0xFF;
    }
  }

  double get machineCycleHz => crystalHz / 12.0;

  double get overflowPeriodUs {
    final ticks = maxCount - (mode == 2 ? th : reloadCount);
    final safeTicks = ticks <= 0 ? maxCount : ticks;
    return (safeTicks / machineCycleHz) * 1e6;
  }

  double get overflowFrequencyHz {
    final pUs = overflowPeriodUs;
    return pUs > 0 ? 1e6 / pUs : 0;
  }

  String get modeLabel {
    switch (mode) {
      case 0:
        return 'Mode 0 — 13-bit Timer (8192 max)';
      case 1:
        return 'Mode 1 — 16-bit Timer (65536 max)';
      case 2:
        return 'Mode 2 — 8-bit Auto-Reload (TH→TL)';
      default:
        return 'Mode 3 — Split Timer (Dual 8-bit T0)';
    }
  }

  int get tmodNibble =>
      ((gate ? 1 : 0) << 3) | ((isCounter ? 1 : 0) << 2) | (mode & 0x03);

  TimerState copyWith({
    int? mode,
    bool? gate,
    bool? isCounter,
    bool? runFlag,
    bool? intPinHigh,
    int? th,
    int? tl,
    bool? overflowFlag,
    int? overflowCount,
    double? crystalHz,
  }) =>
      TimerState(
        timerIndex: timerIndex,
        mode: mode ?? this.mode,
        gate: gate ?? this.gate,
        isCounter: isCounter ?? this.isCounter,
        runFlag: runFlag ?? this.runFlag,
        intPinHigh: intPinHigh ?? this.intPinHigh,
        th: (th ?? this.th) & 0xFF,
        tl: (tl ?? this.tl) & 0xFF,
        overflowFlag: overflowFlag ?? this.overflowFlag,
        overflowCount: overflowCount ?? this.overflowCount,
        crystalHz: crystalHz ?? this.crystalHz,
      );

  @override
  List<Object?> get props => [
        timerIndex,
        mode,
        gate,
        isCounter,
        runFlag,
        intPinHigh,
        th,
        tl,
        overflowFlag,
        overflowCount,
        crystalHz,
      ];
}

class Mcs51TimerEngine {
  const Mcs51TimerEngine._();

  /// Advances timer by [ticks] machine cycles (or external falling edges).
  static TimerState tick(TimerState s, {int ticks = 1, bool forceEdge = false}) {
    if (!forceEdge && (!s.isEffectivelyRunning || s.isCounter)) return s;
    if (forceEdge && !s.isEffectivelyRunning) return s;

    var th = s.th;
    var tl = s.tl;
    var ov = s.overflowFlag;
    var ovCount = s.overflowCount;

    for (var i = 0; i < ticks; i++) {
      if (s.mode == 0) {
        var c = ((th & 0xFF) << 5) | (tl & 0x1F);
        c++;
        if (c >= 8192) {
          c = 0;
          ov = true;
          ovCount++;
        }
        th = (c >> 5) & 0xFF;
        tl = c & 0x1F;
      } else if (s.mode == 1) {
        var c = ((th & 0xFF) << 8) | (tl & 0xFF);
        c++;
        if (c >= 65536) {
          c = 0;
          ov = true;
          ovCount++;
        }
        th = (c >> 8) & 0xFF;
        tl = c & 0xFF;
      } else if (s.mode == 2) {
        tl++;
        if (tl >= 256) {
          tl = th; // Auto-reload from TH!
          ov = true;
          ovCount++;
        }
      } else {
        tl++;
        if (tl >= 256) {
          tl = 0;
          ov = true;
          ovCount++;
        }
      }
    }

    return s.copyWith(th: th, tl: tl, overflowFlag: ov, overflowCount: ovCount);
  }
}
