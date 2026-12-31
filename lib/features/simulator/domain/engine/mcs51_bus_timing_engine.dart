import 'package:equatable/equatable.dart';

enum BusCycleMode {
  internalRom('Internal ROM (EA#=1)', 'Fetches opcodes internally; ALE still pulses twice per machine cycle for compatibility.'),
  externalRom('External ROM (8031, EA#=0)', 'PSEN# strobes external EPROM twice per MC; ALE latches PCL on AD0–AD7 via 74LS373.'),
  movxRead('MOVX A, @DPTR (External RAM)', 'Skips the 2nd ALE pulse during S4–S6 and asserts RD# (P3.7) instead of PSEN#.'),
  movxWrite('MOVX @DPTR, A (External RAM)', 'Skips the 2nd ALE pulse and asserts WR# (P3.6) to latch ACC onto external SRAM.');

  const BusCycleMode(this.label, this.summary);
  final String label;
  final String summary;
}

class BusChannelSample extends Equatable {
  const BusChannelSample({
    required this.name,
    required this.levels,
    this.busLabels,
    this.isActiveLow = false,
  });

  final String name;
  final List<int> levels; // 12 T-states (T1..T12)
  final List<String>? busLabels; // optional diamond bus annotations
  final bool isActiveLow;

  @override
  List<Object?> get props => [name, levels, busLabels, isActiveLow];
}

class Mcs51BusTimingEngine {
  const Mcs51BusTimingEngine._();

  /// Generates 12 T-state (6 S-state) waveforms for 1 MCS-51 machine cycle.
  static List<BusChannelSample> generate(BusCycleMode mode) {
    final xtal = [1, 0, 1, 0, 1, 0, 1, 0, 1, 0, 1, 0];
    List<int> ale;
    List<int> psen;
    List<int> rd;
    List<int> wr;
    List<String> adBus;
    List<String> aHi;

    switch (mode) {
      case BusCycleMode.internalRom:
        ale = [0, 1, 1, 0, 0, 0, 0, 1, 1, 0, 0, 0];
        psen = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
        rd = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
        wr = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
        adBus = const ['HI-Z', 'HI-Z', 'HI-Z', 'HI-Z', 'HI-Z', 'HI-Z', 'HI-Z', 'HI-Z', 'HI-Z', 'HI-Z', 'HI-Z', 'HI-Z'];
        aHi = const ['P2', 'P2', 'P2', 'P2', 'P2', 'P2', 'P2', 'P2', 'P2', 'P2', 'P2', 'P2'];
      case BusCycleMode.externalRom:
        ale = [0, 1, 1, 0, 0, 0, 0, 1, 1, 0, 0, 0];
        psen = [1, 1, 1, 0, 0, 1, 1, 1, 1, 0, 0, 1];
        rd = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
        wr = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
        adBus = const ['PCL', 'PCL', 'PCL', 'OP1', 'OP1', 'HI-Z', 'PCL+1', 'PCL+1', 'PCL+1', 'OP2', 'OP2', 'HI-Z'];
        aHi = const ['PCH', 'PCH', 'PCH', 'PCH', 'PCH', 'PCH', 'PCH', 'PCH', 'PCH', 'PCH', 'PCH', 'PCH'];
      case BusCycleMode.movxRead:
        // Second ALE pulse is skipped during MOVX!
        ale = [0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        psen = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
        rd = [1, 1, 1, 1, 0, 0, 0, 0, 0, 1, 1, 1];
        wr = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
        adBus = const ['DPL', 'DPL', 'DPL', 'HI-Z', 'DATA', 'DATA', 'DATA', 'DATA', 'DATA', 'HI-Z', 'HI-Z', 'HI-Z'];
        aHi = const ['DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH'];
      case BusCycleMode.movxWrite:
        ale = [0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        psen = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
        rd = [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
        wr = [1, 1, 1, 1, 0, 0, 0, 0, 0, 1, 1, 1];
        adBus = const ['DPL', 'DPL', 'DPL', 'ACC', 'ACC', 'ACC', 'ACC', 'ACC', 'ACC', 'HI-Z', 'HI-Z', 'HI-Z'];
        aHi = const ['DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH', 'DPH'];
    }

    return [
      BusChannelSample(name: 'XTAL2', levels: xtal),
      BusChannelSample(name: 'ALE', levels: ale),
      BusChannelSample(name: 'PSEN#', levels: psen, isActiveLow: true),
      BusChannelSample(name: 'RD#', levels: rd, isActiveLow: true),
      BusChannelSample(name: 'WR#', levels: wr, isActiveLow: true),
      BusChannelSample(name: 'AD0–7', levels: const [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], busLabels: adBus),
      BusChannelSample(name: 'A8–15', levels: const [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], busLabels: aHi),
    ];
  }
}
