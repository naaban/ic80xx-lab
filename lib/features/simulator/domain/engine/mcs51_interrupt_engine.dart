import 'package:equatable/equatable.dart';

class Mcs51InterruptSource extends Equatable {
  const Mcs51InterruptSource({
    required this.id,
    required this.name,
    required this.vectorHex,
    required this.ieBit,
    required this.ipBit,
    required this.pollingRank,
  });

  final String id;
  final String name;
  final String vectorHex;
  final int ieBit;
  final int ipBit;
  final int pollingRank; // 0 = highest (INT0)

  @override
  List<Object?> get props => [id, name, vectorHex, ieBit, ipBit, pollingRank];
}

class InterruptState extends Equatable {
  const InterruptState({
    required this.ie,
    required this.ip,
    required this.pendingMask,
    required this.activeStack,
    required this.lastEvent,
    required this.retWarning,
  });

  final int ie;
  final int ip;
  final int pendingMask; // bit index matches pollingRank 0..4
  final List<String> activeStack; // currently executing ISR IDs
  final String lastEvent;
  final bool retWarning;

  bool get globalEnabled => (ie & 0x80) != 0;

  bool isEnabled(Mcs51InterruptSource src) =>
      globalEnabled && ((ie >> src.ieBit) & 1) == 1;

  bool isHighPriority(Mcs51InterruptSource src) => ((ip >> src.ipBit) & 1) == 1;

  InterruptState copyWith({
    int? ie,
    int? ip,
    int? pendingMask,
    List<String>? activeStack,
    String? lastEvent,
    bool? retWarning,
  }) =>
      InterruptState(
        ie: (ie ?? this.ie) & 0xFF,
        ip: (ip ?? this.ip) & 0xFF,
        pendingMask: pendingMask ?? this.pendingMask,
        activeStack: activeStack ?? this.activeStack,
        lastEvent: lastEvent ?? this.lastEvent,
        retWarning: retWarning ?? this.retWarning,
      );

  @override
  List<Object?> get props =>
      [ie, ip, pendingMask, activeStack, lastEvent, retWarning];
}

class Mcs51InterruptEngine {
  const Mcs51InterruptEngine._();

  static const List<Mcs51InterruptSource> sources = [
    Mcs51InterruptSource(id: 'INT0', name: 'External 0 (P3.2)', vectorHex: '0003H', ieBit: 0, ipBit: 0, pollingRank: 0),
    Mcs51InterruptSource(id: 'TF0', name: 'Timer 0 Overflow', vectorHex: '000BH', ieBit: 1, ipBit: 1, pollingRank: 1),
    Mcs51InterruptSource(id: 'INT1', name: 'External 1 (P3.3)', vectorHex: '0013H', ieBit: 2, ipBit: 2, pollingRank: 2),
    Mcs51InterruptSource(id: 'TF1', name: 'Timer 1 Overflow', vectorHex: '001BH', ieBit: 3, ipBit: 3, pollingRank: 3),
    Mcs51InterruptSource(id: 'UART', name: 'Serial RI / TI', vectorHex: '0023H', ieBit: 4, ipBit: 4, pollingRank: 4),
  ];

  static Mcs51InterruptSource byId(String id) =>
      sources.firstWhere((s) => s.id == id);

  static InterruptState trigger(InterruptState state, String sourceId) {
    final src = byId(sourceId);
    final nextPending = state.pendingMask | (1 << src.pollingRank);
    return _arbitrate(
      state.copyWith(
        pendingMask: nextPending,
        lastEvent: 'Triggered ${src.id} (${src.vectorHex})',
      ),
    );
  }

  /// Evaluates pending interrupts obeying 2-level priority preemption and polling order.
  static InterruptState _arbitrate(InterruptState state) {
    if (!state.globalEnabled) {
      return state.copyWith(
        lastEvent: '${state.lastEvent} — masked (EA=0)',
      );
    }

    final activeHigh = state.activeStack.any((id) => state.isHighPriority(byId(id)));
    final activeAny = state.activeStack.isNotEmpty;

    Mcs51InterruptSource? best;
    for (final src in sources) {
      if (((state.pendingMask >> src.pollingRank) & 1) == 0) continue;
      if (!state.isEnabled(src)) continue;
      final isHigh = state.isHighPriority(src);
      if (activeHigh) continue; // Cannot preempt a high-priority ISR
      if (activeAny && !isHigh) continue; // Low-priority cannot preempt active ISR

      if (best == null) {
        best = src;
      } else {
        final bestHigh = state.isHighPriority(best);
        if (isHigh && !bestHigh) {
          best = src;
        } else if (isHigh == bestHigh && src.pollingRank < best.pollingRank) {
          best = src;
        }
      }
    }

    if (best == null) return state;

    final nextPending = state.pendingMask & ~(1 << best.pollingRank);
    final preempted = activeAny ? ' (preempted ${state.activeStack.last}!)' : '';
    return state.copyWith(
      pendingMask: nextPending,
      activeStack: [...state.activeStack, best.id],
      lastEvent: 'Vector → ${best.vectorHex} (${best.id})$preempted',
    );
  }

  static InterruptState returnFromIsr(InterruptState state, {bool usedRetInsteadOfReti = false}) {
    if (state.activeStack.isEmpty) {
      return state.copyWith(lastEvent: 'No active ISR on stack.');
    }
    if (usedRetInsteadOfReti) {
      return state.copyWith(
        retWarning: true,
        lastEvent: 'WARNING: Used RET instead of RETI! Internal priority latch stayed locked.',
      );
    }
    final popped = state.activeStack.last;
    final nextStack = state.activeStack.sublist(0, state.activeStack.length - 1);
    return _arbitrate(
      state.copyWith(
        activeStack: nextStack,
        retWarning: false,
        lastEvent: 'RETI from $popped',
      ),
    );
  }

  static InterruptState toggleIeBit(InterruptState state, int bit) {
    final nextIe = state.ie ^ (1 << bit);
    return _arbitrate(state.copyWith(ie: nextIe));
  }

  static InterruptState toggleIpBit(InterruptState state, int bit) {
    final nextIp = state.ip ^ (1 << bit);
    return state.copyWith(ip: nextIp);
  }
}
