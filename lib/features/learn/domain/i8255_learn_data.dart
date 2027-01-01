import 'ic80xx_learn_data.dart';

/// Exact 40-pin Intel 8255A Programmable Peripheral Interface (DIP-40) pinout.
class I8255LearnData {
  const I8255LearnData._();

  static const List<DipPinInfo> dip40Pins = [
    DipPinInfo(number: 1, name: 'PA3', altFunction: 'Port A bit 3', electricalType: 'I/O 3-State', description: 'Group A programmable Port A bit 3.', mistakeTip: 'On RESET, PA0–PA7 default to Input (high-Z).'),
    DipPinInfo(number: 2, name: 'PA2', altFunction: 'Port A bit 2', electricalType: 'I/O 3-State', description: 'Group A programmable Port A bit 2.', mistakeTip: 'Use a resistor or buffer when driving inductive loads/relays.'),
    DipPinInfo(number: 3, name: 'PA1', altFunction: 'Port A bit 1', electricalType: 'I/O 3-State', description: 'Group A programmable Port A bit 1.', mistakeTip: 'In Mode 2, PA0–PA7 become bidirectional with PC3–PC7 handshaking.'),
    DipPinInfo(number: 4, name: 'PA0', altFunction: 'Port A bit 0', electricalType: 'I/O 3-State', description: 'Group A programmable Port A LSB.', mistakeTip: 'Source current limit is ~1–2 mA (TTL); sink LEDs active-LOW or buffer.'),
    DipPinInfo(number: 5, name: 'RD#', altFunction: 'Read Strobe', electricalType: 'Input', isActiveLow: true, description: 'Active-LOW read strobe from CPU (MEMR# / IOR# / RD#).', mistakeTip: 'Never drive RD# and WR# LOW simultaneously.'),
    DipPinInfo(number: 6, name: 'CS#', altFunction: 'Chip Select', electricalType: 'Input', isActiveLow: true, description: 'Active-LOW chip select from address decoder (74LS138).', mistakeTip: 'Combine with IO/M# = 1 on 8085A for I/O-mapped addressing.'),
    DipPinInfo(number: 7, name: 'GND', altFunction: '0V', electricalType: 'Ground', description: 'System ground reference.', mistakeTip: 'Decouple to pin 26 (VCC) with 0.1 µF ceramic cap.'),
    DipPinInfo(number: 8, name: 'A1', altFunction: 'Addr Select 1', electricalType: 'Input', description: 'Internal register select bit A1 (paired with A0).', mistakeTip: 'A1=1, A0=1 selects the write-only Control Word register.'),
    DipPinInfo(number: 9, name: 'A0', altFunction: 'Addr Select 0', electricalType: 'Input', description: 'Internal register select bit A0 (00=PA, 01=PB, 10=PC, 11=CW).', mistakeTip: 'Connect to latched address bits A0/A1 (from 74LS373).'),
    DipPinInfo(number: 10, name: 'PC7', altFunction: 'OBFA# (Mode 2)', electricalType: 'I/O', description: 'Port C Upper bit 7; Mode 1/2 handshaking OBFA#.', mistakeTip: 'Can be toggled individually with BSR mode (D7 = 0).'),
    DipPinInfo(number: 11, name: 'PC6', altFunction: 'ACKA# (Mode 2)', electricalType: 'I/O', description: 'Port C Upper bit 6; Mode 1/2 handshaking ACKA#.', mistakeTip: 'Check Mode 1/2 pin reassignment before wiring LEDs to PC4–PC7.'),
    DipPinInfo(number: 12, name: 'PC5', altFunction: 'IBFA (Mode 1/2)', electricalType: 'I/O', description: 'Port C Upper bit 5; Input Buffer Full A.', mistakeTip: 'Do not fight IBFA with an external driver when PA is Mode 1/2 input.'),
    DipPinInfo(number: 13, name: 'PC4', altFunction: 'STBA# (Mode 1/2)', electricalType: 'I/O', description: 'Port C Upper bit 4; active-LOW Strobe Input A.', mistakeTip: 'Pull high when unused in Mode 1/2.'),
    DipPinInfo(number: 14, name: 'PC0', altFunction: 'INTRB (Mode 1)', electricalType: 'I/O', description: 'Port C Lower bit 0; Group B Interrupt Request.', mistakeTip: 'Independent direction from PC4–PC7 via control word bit D0.'),
    DipPinInfo(number: 15, name: 'PC1', altFunction: 'OBFB#/IBFB', electricalType: 'I/O', description: 'Port C Lower bit 1; Mode 1 handshaking for Port B.', mistakeTip: 'BSR commands modify output flip-flop only.'),
    DipPinInfo(number: 16, name: 'PC2', altFunction: 'ACKB#/STBB#', electricalType: 'I/O', description: 'Port C Lower bit 2; Mode 1 ACK/STB for Port B.', mistakeTip: 'Note PC0–PC3 pin numbering is split below PC7–PC4!'),
    DipPinInfo(number: 17, name: 'PC3', altFunction: 'INTRA (Mode 1/2)', electricalType: 'I/O', description: 'Port C Lower bit 3; Group A Interrupt Request.', mistakeTip: 'Use INTRA to feed 8085A RST/INTR or 8051 INT0#.'),
    DipPinInfo(number: 18, name: 'PB0', altFunction: 'Port B bit 0', electricalType: 'I/O', description: 'Group B programmable Port B LSB.', mistakeTip: 'Port B supports Mode 0 and Mode 1 (NOT Mode 2).'),
    DipPinInfo(number: 19, name: 'PB1', altFunction: 'Port B bit 1', electricalType: 'I/O', description: 'Group B programmable Port B bit 1.', mistakeTip: 'Outputs retain latched value until next write or Mode Set.'),
    DipPinInfo(number: 20, name: 'PB2', altFunction: 'Port B bit 2', electricalType: 'I/O', description: 'Group B programmable Port B bit 2.', mistakeTip: 'Writing a new I/O Control Word resets all output latches to 00H.'),
    DipPinInfo(number: 21, name: 'PB3', altFunction: 'Port B bit 3', electricalType: 'I/O', description: 'Group B programmable Port B bit 3.', mistakeTip: 'All Port B pins can drive 1 standard TTL load (plus small Darlington sourcing).'),
    DipPinInfo(number: 22, name: 'PB4', altFunction: 'Port B bit 4', electricalType: 'I/O', description: 'Group B programmable Port B bit 4.', mistakeTip: 'Unlike Port C, Port B direction is set for all 8 bits together.'),
    DipPinInfo(number: 23, name: 'PB5', altFunction: 'Port B bit 5', electricalType: 'I/O', description: 'Group B programmable Port B bit 5.', mistakeTip: 'Tie unused inputs via 10 kΩ pull-up to avoid floating noise.'),
    DipPinInfo(number: 24, name: 'PB6', altFunction: 'Port B bit 6', electricalType: 'I/O', description: 'Group B programmable Port B bit 6.', mistakeTip: 'Verify PB direction bit D1 (1=Input, 0=Output).'),
    DipPinInfo(number: 25, name: 'PB7', altFunction: 'Port B bit 7', electricalType: 'I/O', description: 'Group B programmable Port B MSB.', mistakeTip: 'Active-HIGH reset switches PB0–PB7 to Input immediately.'),
    DipPinInfo(number: 26, name: 'VCC', altFunction: '+5V Supply', electricalType: 'Power', description: '+5 V ±5% supply pin (note: pin 26, NOT pin 40!).', mistakeTip: 'Classic wiring mistake! 8255A power is pin 26 (VCC) & pin 7 (GND), not 40/20!'),
    DipPinInfo(number: 27, name: 'D7', altFunction: 'Data Bit 7', electricalType: 'I/O 3-State', description: 'MSB of CPU data bus (D7=1 I/O Mode, D7=0 BSR Mode).', mistakeTip: 'Forgetting D7=1 silently runs a BSR toggle instead of configuring ports!'),
    DipPinInfo(number: 28, name: 'D6', altFunction: 'Data Bit 6', electricalType: 'I/O 3-State', description: 'Data bus bit 6 (Group A mode bit M1).', mistakeTip: 'Connect straight to CPU AD0–AD7 (unlatched bidirectional bus).'),
    DipPinInfo(number: 29, name: 'D5', altFunction: 'Data Bit 5', electricalType: 'I/O 3-State', description: 'Data bus bit 5 (Group A mode bit M0).', mistakeTip: 'D6:D5 = 00 Mode 0, 01 Mode 1, 1x Mode 2.'),
    DipPinInfo(number: 30, name: 'D4', altFunction: 'Data Bit 4', electricalType: 'I/O 3-State', description: 'Data bus bit 4 (Port A dir: 1=In, 0=Out).', mistakeTip: 'Double-check polarity: 1 = Input, 0 = Output (easy to invert!).'),
    DipPinInfo(number: 31, name: 'D3', altFunction: 'Data Bit 3', electricalType: 'I/O 3-State', description: 'Data bus bit 3 (Port C Upper dir / BSR bit select).', mistakeTip: 'Controls PC4–PC7 independently from PC0–PC3.'),
    DipPinInfo(number: 32, name: 'D2', altFunction: 'Data Bit 2', electricalType: 'I/O 3-State', description: 'Data bus bit 2 (Group B mode: 0=Mode 0, 1=Mode 1).', mistakeTip: 'Group B cannot enter Mode 2.'),
    DipPinInfo(number: 33, name: 'D1', altFunction: 'Data Bit 1', electricalType: 'I/O 3-State', description: 'Data bus bit 1 (Port B dir: 1=In, 0=Out).', mistakeTip: 'Control word 80H sets PA, PB, PCU, PCL all as Output.'),
    DipPinInfo(number: 34, name: 'D0', altFunction: 'Data Bit 0', electricalType: 'I/O 3-State', description: 'LSB of CPU data bus (Port C Lower dir / BSR Set=1/Reset=0).', mistakeTip: 'Control word 9BH sets all ports as Input (same as RESET).'),
    DipPinInfo(number: 35, name: 'RESET', altFunction: 'Active-HIGH', electricalType: 'Input', description: 'Active-HIGH reset clears CW and sets PA/PB/PC to Input mode.', mistakeTip: 'Connect to 8085A RESET OUT (active-HIGH), NOT RESET IN#!'),
    DipPinInfo(number: 36, name: 'WR#', altFunction: 'Write Strobe', electricalType: 'Input', isActiveLow: true, description: 'Active-LOW write strobe from CPU (MEMW# / IOW# / WR#).', mistakeTip: 'Use IOW# for I/O-mapped or MEMW# for memory-mapped 8255A.'),
    DipPinInfo(number: 37, name: 'PA7', altFunction: 'Port A bit 7', electricalType: 'I/O 3-State', description: 'Group A programmable Port A MSB.', mistakeTip: 'In Mode 0 Output, PA holds data until overwritten or reset.'),
    DipPinInfo(number: 38, name: 'PA6', altFunction: 'Port A bit 6', electricalType: 'I/O 3-State', description: 'Group A programmable Port A bit 6.', mistakeTip: 'Match active-LOW vs active-HIGH LED logic.'),
    DipPinInfo(number: 39, name: 'PA5', altFunction: 'Port A bit 5', electricalType: 'I/O 3-State', description: 'Group A programmable Port A bit 5.', mistakeTip: 'Buffer with ULN2003 / 74LS244 for high-current peripherals.'),
    DipPinInfo(number: 40, name: 'PA4', altFunction: 'Port A bit 4', electricalType: 'I/O 3-State', description: 'Group A programmable Port A bit 4.', mistakeTip: 'Do not confuse pin 40 with VCC — VCC is pin 26 on the 8255A!'),
  ];
}
