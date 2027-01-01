import 'ic80xx_learn_data.dart';

/// Exact 24-pin Intel 8253 / 8254 Programmable Interval Timer (DIP-24) pinout.
class I8253LearnData {
  const I8253LearnData._();

  static const List<DipPinInfo> dip24Pins = [
    DipPinInfo(number: 1, name: 'D7', altFunction: 'Data Bit 7', electricalType: 'I/O 3-State', description: 'CPU data bus MSB (SC1 bit in control word).', mistakeTip: 'Connect directly to system D0–D7 bus.'),
    DipPinInfo(number: 2, name: 'D6', altFunction: 'Data Bit 6', electricalType: 'I/O 3-State', description: 'CPU data bus bit 6 (SC0 bit in control word).', mistakeTip: 'SC=11 is illegal on 8253 (8254 Read-Back command).'),
    DipPinInfo(number: 3, name: 'D5', altFunction: 'Data Bit 5', electricalType: 'I/O 3-State', description: 'CPU data bus bit 5 (RW1 bit).', mistakeTip: 'Always match LSB/MSB write order to RW1:RW0.'),
    DipPinInfo(number: 4, name: 'D4', altFunction: 'Data Bit 4', electricalType: 'I/O 3-State', description: 'CPU data bus bit 4 (RW0 bit).', mistakeTip: 'RW=00 issues a Counter Latch Command without halting count.'),
    DipPinInfo(number: 5, name: 'D3', altFunction: 'Data Bit 3', electricalType: 'I/O 3-State', description: 'CPU data bus bit 3 (M2 bit).', mistakeTip: 'M2:M1:M0 selects operating Modes 0–5.'),
    DipPinInfo(number: 6, name: 'D2', altFunction: 'Data Bit 2', electricalType: 'I/O 3-State', description: 'CPU data bus bit 2 (M1 bit).', mistakeTip: 'M=110 aliases to Mode 2; M=111 aliases to Mode 3.'),
    DipPinInfo(number: 7, name: 'D1', altFunction: 'Data Bit 1', electricalType: 'I/O 3-State', description: 'CPU data bus bit 1 (M0 bit).', mistakeTip: 'Modes 2 and 3 forbid count N=1.'),
    DipPinInfo(number: 8, name: 'D0', altFunction: 'Data Bit 0', electricalType: 'I/O 3-State', description: 'CPU data bus LSB (BCD=1 / Binary=0).', mistakeTip: 'Load 0000H means 65536 (binary) or 10000 (BCD)!'),
    DipPinInfo(number: 9, name: 'CLK 0', altFunction: 'Counter 0 Clk', electricalType: 'Input', description: 'Clock input for Counter 0 (max 2.6 MHz 8253 / 10 MHz 8254).', mistakeTip: 'Exceeding 2.6 MHz on classic 8253 causes missed counts!'),
    DipPinInfo(number: 10, name: 'OUT 0', altFunction: 'Counter 0 Out', electricalType: 'Output', description: 'Waveform/strobe output of Counter 0.', mistakeTip: 'Mode 2 emits a 1-CLK active-LOW pulse; Mode 3 emits square wave.'),
    DipPinInfo(number: 11, name: 'GATE 0', altFunction: 'Counter 0 Gate', electricalType: 'Input', description: 'Enable/trigger input for Counter 0.', mistakeTip: 'Tie GATE HIGH (+5 V) if always enabled — floating GATE stops counting!'),
    DipPinInfo(number: 12, name: 'GND', altFunction: '0V', electricalType: 'Ground', description: 'System ground reference (pin 12 of DIP-24).', mistakeTip: 'Decouple to pin 24 (VCC) with 0.1 µF ceramic cap.'),
    DipPinInfo(number: 13, name: 'OUT 1', altFunction: 'Counter 1 Out', electricalType: 'Output', description: 'Waveform/strobe output of Counter 1.', mistakeTip: 'Classic PC designs cascade OUT 1 for DRAM refresh.'),
    DipPinInfo(number: 14, name: 'GATE 1', altFunction: 'Counter 1 Gate', electricalType: 'Input', description: 'Enable/trigger input for Counter 1.', mistakeTip: 'Edge-triggered in Modes 1 and 5; level-sensitive in Modes 0, 2, 3, 4.'),
    DipPinInfo(number: 15, name: 'CLK 1', altFunction: 'Counter 1 Clk', electricalType: 'Input', description: 'Clock input for Counter 1.', mistakeTip: 'May be cascaded from OUT 0 for 32-bit frequency division.'),
    DipPinInfo(number: 16, name: 'GATE 2', altFunction: 'Counter 2 Gate', electricalType: 'Input', description: 'Enable/trigger input for Counter 2.', mistakeTip: 'Never leave unused GATE pins floating.'),
    DipPinInfo(number: 17, name: 'OUT 2', altFunction: 'Counter 2 Out', electricalType: 'Output', description: 'Waveform/strobe output of Counter 2.', mistakeTip: 'Often used for baud-rate clocks (8251) or piezo tone generation.'),
    DipPinInfo(number: 18, name: 'CLK 2', altFunction: 'Counter 2 Clk', electricalType: 'Input', description: 'Clock input for Counter 2.', mistakeTip: 'Separate clock domain allowed for each of the 3 counters.'),
    DipPinInfo(number: 19, name: 'A0', altFunction: 'Addr Select 0', electricalType: 'Input', description: 'Register select A0 (00=C0, 01=C1, 10=C2, 11=Control Word).', mistakeTip: 'Connect to latched A0 bus line.'),
    DipPinInfo(number: 20, name: 'A1', altFunction: 'Addr Select 1', electricalType: 'Input', description: 'Register select A1 (paired with A0).', mistakeTip: 'A1=1, A0=1 is the write-only Control Word Register.'),
    DipPinInfo(number: 21, name: 'CS#', altFunction: 'Chip Select', electricalType: 'Input', isActiveLow: true, description: 'Active-LOW chip select from address decoder.', mistakeTip: 'Keep CS# HIGH during unrelated bus transfers.'),
    DipPinInfo(number: 22, name: 'RD#', altFunction: 'Read Strobe', electricalType: 'Input', isActiveLow: true, description: 'Active-LOW read strobe for counter reads.', mistakeTip: 'Latch count (RW=00) before reading 16-bit live counter to avoid tearing!'),
    DipPinInfo(number: 23, name: 'WR#', altFunction: 'Write Strobe', electricalType: 'Input', isActiveLow: true, description: 'Active-LOW write strobe for CW and load values.', mistakeTip: 'Write CW first, then LSB, then MSB when RW=11.'),
    DipPinInfo(number: 24, name: 'VCC', altFunction: '+5V Supply', electricalType: 'Power', description: '+5 V ±5% supply rail (pin 24 of DIP-24).', mistakeTip: 'Place 0.1 µF decoupling cap directly across pins 24 and 12.'),
  ];
}
