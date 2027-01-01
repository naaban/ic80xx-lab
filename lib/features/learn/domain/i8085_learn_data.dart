import '../../simulator_8085/domain/i8085_models.dart';
import 'ic80xx_learn_data.dart';

class I8085InstructionRefEntry {
  const I8085InstructionRefEntry({
    required this.mnemonic,
    required this.group,
    required this.bytes,
    required this.cycles,
    required this.flags,
    required this.summary,
  });

  final String mnemonic;
  final String group;
  final int bytes;
  final String cycles;
  final String flags;
  final String summary;
}

/// Intel 8085A datasheet reference data (DIP-40 pinout, status table, ISA summary).
class I8085LearnData {
  const I8085LearnData._();

  static const List<I8085MachineCycleState> machineCycles = [
    I8085MachineCycleState(
      name: 'Opcode Fetch',
      ioM: 0,
      s1: 1,
      s0: 1,
      description: '4T (or 6T) instruction fetch from memory',
    ),
    I8085MachineCycleState(
      name: 'Memory Read',
      ioM: 0,
      s1: 1,
      s0: 0,
      description: '3T read from RAM/ROM via RD# = 0',
    ),
    I8085MachineCycleState(
      name: 'Memory Write',
      ioM: 0,
      s1: 0,
      s0: 1,
      description: '3T write to RAM via WR# = 0',
    ),
    I8085MachineCycleState(
      name: 'I/O Read',
      ioM: 1,
      s1: 1,
      s0: 0,
      description: '3T IN port read (IO/M# = 1, RD# = 0)',
    ),
    I8085MachineCycleState(
      name: 'I/O Write',
      ioM: 1,
      s1: 0,
      s0: 1,
      description: '3T OUT port write (IO/M# = 1, WR# = 0)',
    ),
    I8085MachineCycleState(
      name: 'Interrupt Ack',
      ioM: 1,
      s1: 1,
      s0: 1,
      description: 'INTA# active; external device supplies RST/CALL opcode',
    ),
    I8085MachineCycleState(
      name: 'HALT',
      ioM: 0,
      s1: 0,
      s0: 0,
      description: 'Bus floats (tri-state); exits on RESET IN# or unmasked INT',
    ),
  ];

  static const List<I8085InstructionRefEntry> isaReference = [
    I8085InstructionRefEntry(mnemonic: 'MOV r1, r2', group: 'Data', bytes: 1, cycles: '4T/7T', flags: '—', summary: 'Copy register/M to register/M (MOV M,M is HLT 76H)'),
    I8085InstructionRefEntry(mnemonic: 'MVI r, d8', group: 'Data', bytes: 2, cycles: '7T/10T', flags: '—', summary: 'Load immediate 8-bit value into register or M'),
    I8085InstructionRefEntry(mnemonic: 'LXI rp, d16', group: 'Data', bytes: 3, cycles: '10T', flags: '—', summary: 'Load 16-bit immediate into BC/DE/HL/SP'),
    I8085InstructionRefEntry(mnemonic: 'LDA / STA a16', group: 'Data', bytes: 3, cycles: '13T', flags: '—', summary: 'Load/store accumulator directly from/to 16-bit address'),
    I8085InstructionRefEntry(mnemonic: 'LHLD / SHLD a16', group: 'Data', bytes: 3, cycles: '16T', flags: '—', summary: 'Load/store HL pair directly (little-endian)'),
    I8085InstructionRefEntry(mnemonic: 'XCHG', group: 'Data', bytes: 1, cycles: '4T', flags: '—', summary: 'Swap HL and DE register pairs'),
    I8085InstructionRefEntry(mnemonic: 'ADD / ADC r', group: 'Arith', bytes: 1, cycles: '4T/7T', flags: 'S Z AC P CY', summary: 'Add register or memory byte to A (with CY for ADC)'),
    I8085InstructionRefEntry(mnemonic: 'SUB / SBB r', group: 'Arith', bytes: 1, cycles: '4T/7T', flags: 'S Z AC P CY', summary: 'Subtract register or memory byte from A'),
    I8085InstructionRefEntry(mnemonic: 'INR / DCR r', group: 'Arith', bytes: 1, cycles: '4T/10T', flags: 'S Z AC P (no CY)', summary: 'Inc/dec 8-bit reg/M — PRESERVES Carry flag!'),
    I8085InstructionRefEntry(mnemonic: 'INX / DCX rp', group: 'Arith', bytes: 1, cycles: '6T', flags: 'NONE', summary: '16-bit inc/dec — does NOT affect any flags!'),
    I8085InstructionRefEntry(mnemonic: 'DAD rp', group: 'Arith', bytes: 1, cycles: '10T', flags: 'CY only', summary: 'HL ← HL + rp (updates ONLY Carry flag)'),
    I8085InstructionRefEntry(mnemonic: 'DAA', group: 'Arith', bytes: 1, cycles: '4T', flags: 'S Z AC P CY', summary: 'Decimal Adjust Accumulator for packed BCD add'),
    I8085InstructionRefEntry(mnemonic: 'ANA / XRA / ORA r', group: 'Logic', bytes: 1, cycles: '4T/7T', flags: 'S Z AC P CY', summary: 'Bitwise logic with A (ANA sets AC=1, CY=0)'),
    I8085InstructionRefEntry(mnemonic: 'CMP r / CPI d8', group: 'Logic', bytes: 1, cycles: '4T/7T', flags: 'S Z AC P CY', summary: 'Compare A − r without overwriting A'),
    I8085InstructionRefEntry(mnemonic: 'RLC / RRC / RAL / RAR', group: 'Logic', bytes: 1, cycles: '4T', flags: 'CY', summary: 'Rotate accumulator left/right (with or through CY)'),
    I8085InstructionRefEntry(mnemonic: 'JMP / Jcc a16', group: 'Branch', bytes: 3, cycles: '7T/10T', flags: '—', summary: 'Unconditional or conditional jump'),
    I8085InstructionRefEntry(mnemonic: 'CALL / RET', group: 'Branch', bytes: 3, cycles: '18T/10T', flags: '—', summary: 'Subroutine call/return using SP stack'),
    I8085InstructionRefEntry(mnemonic: 'PUSH / POP rp', group: 'Stack', bytes: 1, cycles: '12T/10T', flags: 'POP PSW', summary: 'Save/restore BC, DE, HL, or PSW on stack'),
    I8085InstructionRefEntry(mnemonic: 'IN / OUT p8', group: 'I/O', bytes: 2, cycles: '10T', flags: '—', summary: 'Read/write 8-bit I/O port (IO/M# = 1)'),
    I8085InstructionRefEntry(mnemonic: 'SIM / RIM', group: 'Int', bytes: 1, cycles: '4T', flags: '—', summary: 'Set/Read Interrupt Masks (M7.5/6.5/5.5) & SOD/SID'),
    I8085InstructionRefEntry(mnemonic: 'EI / DI / HLT', group: 'Ctrl', bytes: 1, cycles: '4T/5T', flags: '—', summary: 'Enable/disable maskable interrupts or halt CPU'),
  ];

  static const List<DipPinInfo> dip40Pins = [
    DipPinInfo(number: 1, name: 'X1', altFunction: 'Crystal In', electricalType: 'Input', description: 'Crystal or external clock input (internal CLK = f_osc / 2).', mistakeTip: 'Use 6.144 MHz crystal for 3.072 MHz internal clock — max 8085A is 3 MHz (8085AH: 5 MHz).'),
    DipPinInfo(number: 2, name: 'X2', altFunction: 'Crystal Out', electricalType: 'Input', description: 'Second crystal terminal; leave unconnected for external oscillator.', mistakeTip: 'Do not load X1/X2 directly with logic gates — buffer off CLK OUT (pin 37).'),
    DipPinInfo(number: 3, name: 'RESET OUT', altFunction: '—', electricalType: 'Output', description: 'Active-HIGH reset output synchronized to CLK OUT for peripherals.', mistakeTip: 'Use RESET OUT to reset 8255A/8253/peripherals, NOT RESET IN# directly.'),
    DipPinInfo(number: 4, name: 'SOD', altFunction: 'Serial Out', electricalType: 'Output', description: 'Serial Output Data driven by SIM (requires SOE bit 6 = 1).', mistakeTip: 'Bit-banged serial output: SIM ignores D7 unless D6 (SOE) is also set.'),
    DipPinInfo(number: 5, name: 'SID', altFunction: 'Serial In', electricalType: 'Input', description: 'Serial Input Data sampled into A.7 by RIM instruction.', mistakeTip: 'Tie unused SID to GND or pull-up to avoid floating CMOS noise.'),
    DipPinInfo(number: 6, name: 'TRAP', altFunction: 'RST 4.5 (0024H)', electricalType: 'Input', description: 'Non-maskable interrupt (highest priority). Rising edge + HIGH level sensitive.', mistakeTip: 'Never leave TRAP floating! Tie to GND if unused — it cannot be disabled by DI or SIM.'),
    DipPinInfo(number: 7, name: 'RST 7.5', altFunction: '003CH', electricalType: 'Input', description: 'Rising-edge triggered, latched maskable interrupt.', mistakeTip: 'Clear latched pending bit via SIM with R7.5 (bit 4) = 1.'),
    DipPinInfo(number: 8, name: 'RST 6.5', altFunction: '0034H', electricalType: 'Input', description: 'HIGH level-sensitive maskable interrupt (higher than 5.5).', mistakeTip: 'Hold HIGH until acknowledged; tie to GND if unused.'),
    DipPinInfo(number: 9, name: 'RST 5.5', altFunction: '002CH', electricalType: 'Input', description: 'HIGH level-sensitive maskable interrupt.', mistakeTip: 'Mask with SIM (MSE=1, M5.5=1) or tie to GND when unused.'),
    DipPinInfo(number: 10, name: 'INTR', altFunction: 'Interrupt Req', electricalType: 'Input', description: 'General-purpose level-triggered interrupt (lowest priority).', mistakeTip: 'Requires external interrupt controller (e.g., 8259A) to place RST/CALL on bus during INTA#.'),
    DipPinInfo(number: 11, name: 'INTA#', altFunction: 'Int Ack', electricalType: 'Output', isActiveLow: true, description: 'Active-LOW acknowledge pulse replacing RD# for INTR.', mistakeTip: 'Never wire INTA# to memory CS# — use it only to gate the vector opcode.'),
    DipPinInfo(number: 12, name: 'AD0', altFunction: 'A0 / D0', electricalType: 'I/O 3-State', description: 'Multiplexed low address (T1) / data bit 0 (T2–T3).', mistakeTip: 'Demultiplex AD0–AD7 with a 74LS373 latch clocked by falling edge of ALE (pin 30).'),
    DipPinInfo(number: 13, name: 'AD1', altFunction: 'A1 / D1', electricalType: 'I/O 3-State', description: 'Multiplexed low address / data bit 1.', mistakeTip: 'Keep latch close to 8085A to preserve address setup time.'),
    DipPinInfo(number: 14, name: 'AD2', altFunction: 'A2 / D2', electricalType: 'I/O 3-State', description: 'Multiplexed low address / data bit 2.', mistakeTip: 'AD0–AD7 floats during HALT and HLDA DMA cycles.'),
    DipPinInfo(number: 15, name: 'AD3', altFunction: 'A3 / D3', electricalType: 'I/O 3-State', description: 'Multiplexed low address / data bit 3.', mistakeTip: 'Use bidirectional transceiver (74LS245) if driving >1 TTL bus load.'),
    DipPinInfo(number: 16, name: 'AD4', altFunction: 'A4 / D4', electricalType: 'I/O 3-State', description: 'Multiplexed low address / data bit 4.', mistakeTip: 'Never connect ADx straight to unbuffered LEDs — latch or buffer first.'),
    DipPinInfo(number: 17, name: 'AD5', altFunction: 'A5 / D5', electricalType: 'I/O 3-State', description: 'Multiplexed low address / data bit 5.', mistakeTip: 'Sample address on ALE falling edge, NOT rising edge.'),
    DipPinInfo(number: 18, name: 'AD6', altFunction: 'A6 / D6', electricalType: 'I/O 3-State', description: 'Multiplexed low address / data bit 6.', mistakeTip: 'Check bus contention if EPROM OE# stays low during writes.'),
    DipPinInfo(number: 19, name: 'AD7', altFunction: 'A7 / D7', electricalType: 'I/O 3-State', description: 'Multiplexed low address / data bit 7.', mistakeTip: 'Always route AD0–AD7 together through one 74LS373.'),
    DipPinInfo(number: 20, name: 'VSS', altFunction: 'GND', electricalType: 'Ground', description: '0 V system ground reference.', mistakeTip: 'Use short low-inductance return path + 0.1 µF decoupling cap to pin 40.'),
    DipPinInfo(number: 21, name: 'A8', altFunction: '—', electricalType: 'Output 3-State', description: 'High-order address bus bit 8 (non-multiplexed).', mistakeTip: 'A8–A15 remain valid throughout the entire machine cycle.'),
    DipPinInfo(number: 22, name: 'A9', altFunction: '—', electricalType: 'Output 3-State', description: 'High-order address bus bit 9.', mistakeTip: 'Used with A10–A15 for 74LS138 memory bank decoding.'),
    DipPinInfo(number: 23, name: 'A10', altFunction: '—', electricalType: 'Output 3-State', description: 'High-order address bus bit 10.', mistakeTip: 'No latch required on A8–A15.'),
    DipPinInfo(number: 24, name: 'A11', altFunction: '—', electricalType: 'Output 3-State', description: 'High-order address bus bit 11.', mistakeTip: 'Floats during HOLD acknowledge (HLDA=1).'),
    DipPinInfo(number: 25, name: 'A12', altFunction: '—', electricalType: 'Output 3-State', description: 'High-order address bus bit 12.', mistakeTip: 'Standard 4 KB chip-select boundaries use A12–A15.'),
    DipPinInfo(number: 26, name: 'A13', altFunction: '—', electricalType: 'Output 3-State', description: 'High-order address bus bit 13.', mistakeTip: 'Standard 8 KB EPROM (2764) decoding uses A13–A15.'),
    DipPinInfo(number: 27, name: 'A14', altFunction: '—', electricalType: 'Output 3-State', description: 'High-order address bus bit 14.', mistakeTip: 'Combine with IO/M# = 0 for memory CS# decode.'),
    DipPinInfo(number: 28, name: 'A15', altFunction: '—', electricalType: 'Output 3-State', description: 'Most significant address bus bit 15 (64 KB space).', mistakeTip: 'Unlike 8051, 8085A has NO internal ROM/RAM — 0000H must map to external EPROM!'),
    DipPinInfo(number: 29, name: 'S0', altFunction: 'Status 0', electricalType: 'Output', description: 'Encoded status signal S0 (with S1 and IO/M#).', mistakeTip: 'S1=1, S0=1, IO/M#=0 indicates Opcode Fetch.'),
    DipPinInfo(number: 30, name: 'ALE', altFunction: 'Addr Latch En', electricalType: 'Output', description: 'Active-HIGH pulse during T1 to latch AD0–AD7 into 74LS373.', mistakeTip: 'Do not confuse with 8051 ALE: 8085A pulses ALE on every memory AND I/O cycle.'),
    DipPinInfo(number: 31, name: 'WR#', altFunction: 'Write Strobe', electricalType: 'Output 3-State', isActiveLow: true, description: 'Active-LOW write strobe for memory (IO/M#=0) or I/O (IO/M#=1).', mistakeTip: 'Gate with IO/M# to derive separate MEMW# and IOW# strobes.'),
    DipPinInfo(number: 32, name: 'RD#', altFunction: 'Read Strobe', electricalType: 'Output 3-State', isActiveLow: true, description: 'Active-LOW read strobe for memory or I/O devices.', mistakeTip: 'Gate with IO/M# to derive separate MEMR# and IOR# strobes.'),
    DipPinInfo(number: 33, name: 'S1', altFunction: 'Status 1', electricalType: 'Output', description: 'Encoded status signal S1 (1 for Read/Fetch, 0 for Write/Halt).', mistakeTip: 'Combine S1, S0, IO/M# to inspect exact machine cycle on a logic analyzer.'),
    DipPinInfo(number: 34, name: 'IO/M#', altFunction: 'I/O or Memory', electricalType: 'Output 3-State', description: 'HIGH = I/O port access (IN/OUT); LOW = Memory access.', mistakeTip: 'Critical difference from 8051: 8085A uses IO/M# instead of PSEN#.'),
    DipPinInfo(number: 35, name: 'READY', altFunction: 'Wait State', electricalType: 'Input', description: 'Sampled in T2; pulling LOW inserts WAIT states for slow memory/I/O.', mistakeTip: 'Tie READY HIGH (+5 V via 10 kΩ) if no wait states are needed — floating READY hangs CPU.'),
    DipPinInfo(number: 36, name: 'RESET IN#', altFunction: 'Active-LOW Reset', electricalType: 'Input', isActiveLow: true, description: 'Active-LOW reset clears PC=0000H, disables interrupts, drives RESET OUT=1.', mistakeTip: 'Opposite polarity of 8051! 8085A RESET IN# is active-LOW (use RC to GND + diode).'),
    DipPinInfo(number: 37, name: 'CLK OUT', altFunction: 'System Clock', electricalType: 'Output', description: 'System clock output at half crystal frequency (f_osc / 2).', mistakeTip: 'Use CLK OUT to clock peripherals (8253, UART, wait-state logic).'),
    DipPinInfo(number: 38, name: 'HLDA', altFunction: 'Hold Ack', electricalType: 'Output', description: 'Active-HIGH acknowledge when 8085A floats buses for DMA.', mistakeTip: 'External DMA master (8257/8237) drives buses only while HLDA=1.'),
    DipPinInfo(number: 39, name: 'HOLD', altFunction: 'DMA Request', electricalType: 'Input', description: 'Active-HIGH request asking CPU to relinquish address/data/control bus.', mistakeTip: 'Tie HOLD to GND if DMA is unused — floating HOLD freezes the CPU.'),
    DipPinInfo(number: 40, name: 'VCC', altFunction: '+5V Supply', electricalType: 'Power', description: '+5 V ±5% single-rail DC supply (simplified vs 8080 3-rail supply).', mistakeTip: 'Place a 0.1 µF ceramic decoupling cap directly between pins 40 and 20.'),
  ];
}
