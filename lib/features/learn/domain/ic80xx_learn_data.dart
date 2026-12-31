import '../../simulator/domain/models/ic80xx_models.dart';

class DipPinInfo {
  const DipPinInfo({
    required this.number,
    required this.name,
    required this.altFunction,
    required this.electricalType,
    required this.description,
    required this.mistakeTip,
    this.isActiveLow = false,
  });

  final int number;
  final String name;
  final String altFunction;
  final String electricalType;
  final String description;
  final String mistakeTip;
  final bool isActiveLow;
}

class ArchBlockInfo {
  const ArchBlockInfo({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.details,
  });

  final String id;
  final String title;
  final String subtitle;
  final String details;
}

class InstructionRefEntry {
  const InstructionRefEntry({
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
  final int cycles;
  final String flags;
  final String summary;
}

class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
  });

  final String id;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
}

class Ic80xxLearnData {
  const Ic80xxLearnData._();

  static List<DipPinInfo> dip40Pins(Mcs51Variant variant) {
    final p10Alt = variant == Mcs51Variant.ic8052 ? 'T2 (Timer 2 Ext)' : '—';
    final p11Alt = variant == Mcs51Variant.ic8052 ? 'T2EX (Capture)' : '—';
    final p15Alt = variant == Mcs51Variant.at89s51 ? 'MOSI (ISP)' : '—';
    final p16Alt = variant == Mcs51Variant.at89s51 ? 'MISO (ISP)' : '—';
    final p17Alt = variant == Mcs51Variant.at89s51 ? 'SCK (ISP)' : '—';
    final eaDesc = variant == Mcs51Variant.ic8031
        ? 'MUST be tied LOW (GND) on ROMless 8031 so all code fetches use external EPROM.'
        : 'Tie HIGH (VCC) to execute from internal ROM; tie LOW (GND) to force external ROM.';

    return [
      DipPinInfo(number: 1, name: 'P1.0', altFunction: p10Alt, electricalType: 'Quasi-Bidir I/O', description: 'General-purpose port 1 bit 0 with internal pull-up.', mistakeTip: 'Avoid sourcing LEDs; wire active-LOW to sink current.'),
      DipPinInfo(number: 2, name: 'P1.1', altFunction: p11Alt, electricalType: 'Quasi-Bidir I/O', description: 'General-purpose port 1 bit 1 with internal pull-up.', mistakeTip: 'Write 1 to latch before reading as an input.'),
      const DipPinInfo(number: 3, name: 'P1.2', altFunction: '—', electricalType: 'Quasi-Bidir I/O', description: 'General-purpose port 1 bit 2.', mistakeTip: 'Keep total package sink current under ~71 mA.'),
      const DipPinInfo(number: 4, name: 'P1.3', altFunction: '—', electricalType: 'Quasi-Bidir I/O', description: 'General-purpose port 1 bit 3.', mistakeTip: 'Use 330 Ω–470 Ω series resistor with LEDs.'),
      const DipPinInfo(number: 5, name: 'P1.4', altFunction: '—', electricalType: 'Quasi-Bidir I/O', description: 'General-purpose port 1 bit 4.', mistakeTip: 'Avoid driving relay coils directly; use NPN + flyback diode.'),
      DipPinInfo(number: 6, name: 'P1.5', altFunction: p15Alt, electricalType: 'Quasi-Bidir I/O', description: 'General-purpose port 1 bit 5.', mistakeTip: variant == Mcs51Variant.at89s51 ? 'Shared with ISP MOSI during flashing.' : 'Standard GPIO.'),
      DipPinInfo(number: 7, name: 'P1.6', altFunction: p16Alt, electricalType: 'Quasi-Bidir I/O', description: 'General-purpose port 1 bit 6.', mistakeTip: variant == Mcs51Variant.at89s51 ? 'Isolate heavy loads during ISP programming.' : 'Standard GPIO.'),
      DipPinInfo(number: 8, name: 'P1.7', altFunction: p17Alt, electricalType: 'Quasi-Bidir I/O', description: 'General-purpose port 1 bit 7.', mistakeTip: variant == Mcs51Variant.at89s51 ? 'Shared with ISP clock SCK.' : 'Standard GPIO.'),
      const DipPinInfo(number: 9, name: 'RST', altFunction: 'Active-HIGH Reset', electricalType: 'Input (Schmitt)', description: 'Hold HIGH >= 2 machine cycles while oscillator runs to reset (PC=0000H, SP=07H, P0–P3=FFH).', mistakeTip: 'Opposite of 8085/8086! Classic 8051 RST is active-HIGH (10 µF to VCC, 10 kΩ to GND).'),
      const DipPinInfo(number: 10, name: 'P3.0', altFunction: 'RXD (Serial In)', electricalType: 'Quasi-Bidir I/O', description: 'UART receive input / Port 3 bit 0.', mistakeTip: 'Never wire directly to RS-232 ±12 V — use MAX232!'),
      const DipPinInfo(number: 11, name: 'P3.1', altFunction: 'TXD (Serial Out)', electricalType: 'Quasi-Bidir I/O', description: 'UART transmit output / Port 3 bit 1.', mistakeTip: 'Requires 11.0592 MHz crystal for 0.00% error at 9600 bps.'),
      const DipPinInfo(number: 12, name: 'P3.2', altFunction: 'INT0#', electricalType: 'Quasi-Bidir I/O', description: 'External interrupt 0 (vector 0003H) & Timer 0 GATE input.', mistakeTip: 'Set TCON.IT0=1 for falling-edge trigger to avoid repeated level triggers.', isActiveLow: true),
      const DipPinInfo(number: 13, name: 'P3.3', altFunction: 'INT1#', electricalType: 'Quasi-Bidir I/O', description: 'External interrupt 1 (vector 0013H) & Timer 1 GATE input.', mistakeTip: 'Debounce mechanical switches in RC or software.', isActiveLow: true),
      const DipPinInfo(number: 14, name: 'P3.4', altFunction: 'T0', electricalType: 'Quasi-Bidir I/O', description: 'Timer 0 external event counter input (falling edge).', mistakeTip: 'Max external count rate is f_osc / 24.'),
      const DipPinInfo(number: 15, name: 'P3.5', altFunction: 'T1', electricalType: 'Quasi-Bidir I/O', description: 'Timer 1 external event counter input (falling edge).', mistakeTip: 'Check C/T# bit in TMOD=1 for counting.'),
      const DipPinInfo(number: 16, name: 'P3.6', altFunction: 'WR#', electricalType: 'Quasi-Bidir I/O', description: 'External data memory write strobe (MOVX @DPTR, A).', mistakeTip: 'Connect to SRAM WE# pin.', isActiveLow: true),
      const DipPinInfo(number: 17, name: 'P3.7', altFunction: 'RD#', electricalType: 'Quasi-Bidir I/O', description: 'External data memory read strobe (MOVX A, @DPTR).', mistakeTip: 'Connect to SRAM OE# pin.', isActiveLow: true),
      const DipPinInfo(number: 18, name: 'XTAL2', altFunction: 'Osc Output', electricalType: 'Output', description: 'Output of inverting oscillator amplifier.', mistakeTip: 'Pair with 22–33 pF load capacitor to GND close to pin.'),
      const DipPinInfo(number: 19, name: 'XTAL1', altFunction: 'Osc Input', electricalType: 'Input', description: 'Input to inverting oscillator amplifier & internal clock.', mistakeTip: 'Minimize PCB trace length; keep ground return short.'),
      const DipPinInfo(number: 20, name: 'GND', altFunction: 'VSS (0 V)', electricalType: 'Power', description: 'Reference ground.', mistakeTip: 'Place 0.1 µF ceramic decoupling cap directly between pin 40 and pin 20.'),
      const DipPinInfo(number: 21, name: 'P2.0', altFunction: 'A8', electricalType: 'Quasi-Bidir I/O', description: 'Port 2 bit 0 / high address byte A8 during external fetch/MOVX.', mistakeTip: 'Unusable as GPIO when interfacing external 64 KB memory.'),
      const DipPinInfo(number: 22, name: 'P2.1', altFunction: 'A9', electricalType: 'Quasi-Bidir I/O', description: 'Port 2 bit 1 / address line A9.', mistakeTip: 'Write 1 to latch before using as input.'),
      const DipPinInfo(number: 23, name: 'P2.2', altFunction: 'A10', electricalType: 'Quasi-Bidir I/O', description: 'Port 2 bit 2 / address line A10.', mistakeTip: 'Check MOVX @R0 uses P2 latch as upper byte.'),
      const DipPinInfo(number: 24, name: 'P2.3', altFunction: 'A11', electricalType: 'Quasi-Bidir I/O', description: 'Port 2 bit 3 / address line A11.', mistakeTip: 'Same quasi-bidirectional drive rules as P1.'),
      const DipPinInfo(number: 25, name: 'P2.4', altFunction: 'A12', electricalType: 'Quasi-Bidir I/O', description: 'Port 2 bit 4 / address line A12.', mistakeTip: 'Keep fan-out within TTL limits.'),
      const DipPinInfo(number: 26, name: 'P2.5', altFunction: 'A13', electricalType: 'Quasi-Bidir I/O', description: 'Port 2 bit 5 / address line A13.', mistakeTip: 'Standard GPIO when no external bus is used.'),
      const DipPinInfo(number: 27, name: 'P2.6', altFunction: 'A14', electricalType: 'Quasi-Bidir I/O', description: 'Port 2 bit 6 / address line A14.', mistakeTip: 'Standard GPIO when no external bus is used.'),
      const DipPinInfo(number: 28, name: 'P2.7', altFunction: 'A15', electricalType: 'Quasi-Bidir I/O', description: 'Port 2 bit 7 / MSB address line A15.', mistakeTip: 'Often feeds chip-select address decoder.'),
      const DipPinInfo(number: 29, name: 'PSEN#', altFunction: 'Program Store EN', electricalType: 'Output', description: 'Read strobe for external program ROM (EPROM OE#).', mistakeTip: 'Strobes twice per MC for ROM; NOT asserted for MOVX RAM.', isActiveLow: true),
      const DipPinInfo(number: 30, name: 'ALE/PROG#', altFunction: 'Addr Latch EN', electricalType: 'Output', description: 'Pulses at f_osc/6 to latch A0–A7 into 74LS373/74HC573.', mistakeTip: 'Skips 2nd pulse during MOVX. Also serves as PROG# on flash/EPROM.', isActiveLow: false),
      DipPinInfo(number: 31, name: 'EA#/VPP', altFunction: 'External Access', electricalType: 'Input', description: eaDesc, mistakeTip: 'NEVER leave EA# floating — always tie firmly to VCC or GND!', isActiveLow: true),
      const DipPinInfo(number: 32, name: 'P0.7', altFunction: 'AD7', electricalType: 'Open-Drain I/O', description: 'Port 0 bit 7 / muxed A7–D7.', mistakeTip: 'Requires external 10 kΩ pull-up resistor for GPIO!'),
      const DipPinInfo(number: 33, name: 'P0.6', altFunction: 'AD6', electricalType: 'Open-Drain I/O', description: 'Port 0 bit 6 / muxed A6–D6.', mistakeTip: 'Floats Hi-Z when written 1 without pull-up.'),
      const DipPinInfo(number: 34, name: 'P0.5', altFunction: 'AD5', electricalType: 'Open-Drain I/O', description: 'Port 0 bit 5 / muxed A5–D5.', mistakeTip: 'Use 8-pin bussed resistor SIP for clean breadboards.'),
      const DipPinInfo(number: 35, name: 'P0.4', altFunction: 'AD4', electricalType: 'Open-Drain I/O', description: 'Port 0 bit 4 / muxed A4–D4.', mistakeTip: 'Feeds 74LS373 latch when using external memory.'),
      const DipPinInfo(number: 36, name: 'P0.3', altFunction: 'AD3', electricalType: 'Open-Drain I/O', description: 'Port 0 bit 3 / muxed A3–D3.', mistakeTip: 'No external pull-up needed ONLY when used as AD0–AD7 bus.'),
      const DipPinInfo(number: 37, name: 'P0.2', altFunction: 'AD2', electricalType: 'Open-Drain I/O', description: 'Port 0 bit 2 / muxed A2–D2.', mistakeTip: 'Open-drain can sink more current (~26 mA) than P1–P3.'),
      const DipPinInfo(number: 38, name: 'P0.1', altFunction: 'AD1', electricalType: 'Open-Drain I/O', description: 'Port 0 bit 1 / muxed A1–D1.', mistakeTip: 'Always check pull-up SIP pin 1 connects to VCC.'),
      const DipPinInfo(number: 39, name: 'P0.0', altFunction: 'AD0', electricalType: 'Open-Drain I/O', description: 'Port 0 bit 0 / muxed A0–D0.', mistakeTip: 'Classic #1 lab bug: forgetting P0 pull-up network!'),
      const DipPinInfo(number: 40, name: 'VCC', altFunction: '+5 V Supply', electricalType: 'Power', description: 'Regulated +5 V ±10% supply.', mistakeTip: 'Bypass with 100 nF ceramic + 10 µF bulk near pins 40 & 20.'),
    ];
  }

  static const List<ArchBlockInfo> archBlocks = [
    ArchBlockInfo(id: 'alu', title: '8-bit ALU + ACC / B', subtitle: 'Arithmetic & Boolean Engine', details: 'Executes 8-bit add/sub/logic plus single-instruction 8×8 MUL AB and DIV AB (4 MC). Also includes a dedicated 1-bit Boolean processor.'),
    ArchBlockInfo(id: 'psw', title: 'PSW (0xD0)', subtitle: 'CY · AC · F0 · RS1 · RS0 · OV · — · P', details: 'Tracks Carry, Auxiliary Carry (BCD), signed Overflow, Even Parity of ACC, and active Register Bank (RS1:RS0 = 00..11).'),
    ArchBlockInfo(id: 'dptr', title: 'DPTR & PC (16-bit)', subtitle: 'DPH:DPL + Program Counter', details: 'Addresses up to 64 KB external ROM (MOVC) and 64 KB external RAM (MOVX). Separate Harvard code & data buses.'),
    ArchBlockInfo(id: 'iram', title: 'Internal RAM (128 / 256 B)', subtitle: 'Banks · Bit Area · Scratchpad', details: '00H–1FH: 4 register banks (R0–R7). 20H–2FH: 128 bit-addressable bits (00H–7FH). 30H–7FH: general RAM & stack. 8052 adds 80H–FFH indirect RAM.'),
    ArchBlockInfo(id: 'sfr', title: 'SFR Map (80H–FFH)', subtitle: 'Direct-Address Peripherals', details: 'Memory-mapped control registers: P0–P3, SP, TMOD, TCON, TH/TL, SCON, SBUF, IE, IP, PCON, PSW, ACC, B. Addresses divisible by 8 are bit-addressable.'),
    ArchBlockInfo(id: 'clock', title: 'Oscillator ÷ 12', subtitle: '1 Machine Cycle = 12 T-states', details: 'Classic HMOS/CMOS 8051 runs 6 S-states (S1P1..S6P2) per machine cycle. At 11.0592 MHz, 1 MC = 1.085 µs; at 12 MHz, 1 MC = 1.000 µs.'),
    ArchBlockInfo(id: 'timers', title: 'Timers 0 & 1 (+T2 on 8052)', subtitle: 'Modes 0–3, C/T# & GATE', details: '16-bit up-counters incrementing every MC (timer) or falling edge on T0/T1 (counter). Mode 2 auto-reload drives UART baud rates.'),
    ArchBlockInfo(id: 'uart', title: 'Full-Duplex UART', subtitle: 'SCON · SBUF · PCON.SMOD', details: 'Supports Mode 0 (shift reg), Mode 1 (8N1 variable baud), Mode 2 (9-bit fixed), Mode 3 (9-bit variable).'),
  ];

  static const List<InstructionRefEntry> instructions = [
    InstructionRefEntry(mnemonic: 'MOV A, #data', group: 'Data', bytes: 2, cycles: 1, flags: 'P', summary: 'Load immediate 8-bit constant into ACC.'),
    InstructionRefEntry(mnemonic: 'MOV DPTR, #data16', group: 'Data', bytes: 3, cycles: 2, flags: '—', summary: 'Load 16-bit address/constant into DPH:DPL.'),
    InstructionRefEntry(mnemonic: 'MOVC A, @A+DPTR', group: 'Data', bytes: 1, cycles: 2, flags: 'P', summary: 'Read lookup byte from program ROM (lookup tables).'),
    InstructionRefEntry(mnemonic: 'MOVX A, @DPTR', group: 'Data', bytes: 1, cycles: 2, flags: 'P', summary: 'Read byte from external data RAM (asserts RD#, skips 2nd ALE).'),
    InstructionRefEntry(mnemonic: 'MOVX @DPTR, A', group: 'Data', bytes: 1, cycles: 2, flags: '—', summary: 'Write ACC to external data RAM (asserts WR#).'),
    InstructionRefEntry(mnemonic: 'PUSH direct', group: 'Data', bytes: 2, cycles: 2, flags: '—', summary: 'Pre-increment SP then store direct byte to IRAM[SP].'),
    InstructionRefEntry(mnemonic: 'POP direct', group: 'Data', bytes: 2, cycles: 2, flags: '—', summary: 'Read IRAM[SP] into direct address then decrement SP.'),
    InstructionRefEntry(mnemonic: 'ADD A, src', group: 'Arithmetic', bytes: 2, cycles: 1, flags: 'CY, AC, OV, P', summary: 'Add operand to ACC updating carry, aux carry, and overflow.'),
    InstructionRefEntry(mnemonic: 'ADDC A, src', group: 'Arithmetic', bytes: 2, cycles: 1, flags: 'CY, AC, OV, P', summary: 'Add operand + Carry flag (multi-byte addition).'),
    InstructionRefEntry(mnemonic: 'SUBB A, src', group: 'Arithmetic', bytes: 2, cycles: 1, flags: 'CY, AC, OV, P', summary: 'Subtract operand and borrow (CY) from ACC.'),
    InstructionRefEntry(mnemonic: 'DA A', group: 'Arithmetic', bytes: 1, cycles: 1, flags: 'CY, P', summary: 'Decimal adjust ACC after packed BCD ADD/ADDC.'),
    InstructionRefEntry(mnemonic: 'MUL AB', group: 'Arithmetic', bytes: 1, cycles: 4, flags: 'CY=0, OV, P', summary: 'Unsigned 8×8 multiply; low byte→A, high byte→B.'),
    InstructionRefEntry(mnemonic: 'DIV AB', group: 'Arithmetic', bytes: 1, cycles: 4, flags: 'CY=0, OV, P', summary: 'Unsigned A÷B; quotient→A, remainder→B (OV=1 if B=0).'),
    InstructionRefEntry(mnemonic: 'ANL / ORL / XRL', group: 'Logical', bytes: 2, cycles: 1, flags: 'P', summary: 'Bitwise AND, OR, or XOR on bytes.'),
    InstructionRefEntry(mnemonic: 'RLC / RRC A', group: 'Logical', bytes: 1, cycles: 1, flags: 'CY, P', summary: 'Rotate ACC left/right through the Carry flag.'),
    InstructionRefEntry(mnemonic: 'SWAP A', group: 'Logical', bytes: 1, cycles: 1, flags: 'P', summary: 'Exchange upper and lower nibbles of ACC.'),
    InstructionRefEntry(mnemonic: 'SETB / CLR bit', group: 'Boolean', bytes: 2, cycles: 1, flags: 'if C', summary: 'Set or clear an addressable bit (20H–2FH or SFR%8==0).'),
    InstructionRefEntry(mnemonic: 'JB / JNB bit, rel', group: 'Boolean', bytes: 3, cycles: 2, flags: '—', summary: 'Jump if bit is set / not set.'),
    InstructionRefEntry(mnemonic: 'DJNZ Rn, rel', group: 'Branch', bytes: 2, cycles: 2, flags: '—', summary: 'Decrement Rn and jump if non-zero (core delay loop op).'),
    InstructionRefEntry(mnemonic: 'CJNE A, #d, rel', group: 'Branch', bytes: 3, cycles: 2, flags: 'CY', summary: 'Compare and jump if not equal; CY=1 if A < operand.'),
    InstructionRefEntry(mnemonic: 'LCALL addr16', group: 'Branch', bytes: 3, cycles: 2, flags: '—', summary: 'Push 16-bit return address onto stack and jump.'),
    InstructionRefEntry(mnemonic: 'RET / RETI', group: 'Branch', bytes: 1, cycles: 2, flags: '—', summary: 'Return from subroutine / ISR (RETI restores priority latch!).'),
  ];

  static const List<String> operatingModesNotes = [
    'Harvard Architecture: separate 64 KB Program (code) and 64 KB External Data (XRAM) spaces.',
    'Addressing Modes: Immediate (#25H), Register (R0–R7), Direct (30H, P1), Register Indirect (@R0/@R1), Indexed (@A+DPTR / @A+PC), Bit.',
    'Port 0 is open-drain: always fit external 10 kΩ pull-ups for GPIO; no pull-ups needed when muxed as AD0–AD7.',
    'P1–P3 are quasi-bidirectional: write 1 to the port latch before reading an external pin as an input.',
    'EA# = 1 executes internal ROM (up to 4 KB / 8 KB); EA# = 0 (required on 8031) fetches all code externally via PSEN#.',
  ];

  static const List<QuizQuestion> quizQuestions = [
    QuizQuestion(
      id: 'q1',
      prompt: 'Why is 11.0592 MHz preferred over 12 MHz for 9600 bps 8051 UART?',
      options: [
        'It gives 0.00% baud error (exact integer divisor)',
        '12 MHz cannot drive Timer 1 in Mode 2',
        '11.0592 MHz halves power consumption',
        'It allows using P0 without pull-ups',
      ],
      correctIndex: 0,
      explanation: 'At 11.0592 MHz, 11059200 / (12 × 32 × 9600) = 3 exactly (TH1 = 0xFD), giving 0.00% error vs ~8.51% error at 12 MHz.',
    ),
    QuizQuestion(
      id: 'q2',
      prompt: 'What happens when you write 1 to Port 0 on an 8051 with no external pull-ups?',
      options: [
        'It outputs a clean +5 V TTL high',
        'It floats in high-impedance (open-drain)',
        'It resets the microcontroller',
        'It enables internal pull-down resistors',
      ],
      correctIndex: 1,
      explanation: 'Port 0 has open-drain MOSFET drivers with no internal pull-up when used as general-purpose I/O.',
    ),
    QuizQuestion(
      id: 'q3',
      prompt: 'What is the value of SP immediately after a hardware reset on an 8051?',
      options: ['00H', '07H', '20H', '7FH'],
      correctIndex: 1,
      explanation: 'SP resets to 07H so the first PUSH/LCALL writes to 08H (start of Register Bank 1).',
    ),
    QuizQuestion(
      id: 'q4',
      prompt: 'Why must an LED be wired active-LOW (sinking) on classic 8051 P1/P2/P3 pins?',
      options: [
        'The pins cannot output logic 1',
        'Ports sink much more current than their weak internal pull-ups can source',
        'LEDs are reverse-biased otherwise',
        'Active-HIGH disables Timer 0',
      ],
      correctIndex: 1,
      explanation: 'Quasi-bidirectional ports sink ~10–15 mA strongly to GND but only source ~100–200 µA through internal pull-ups.',
    ),
    QuizQuestion(
      id: 'q5',
      prompt: 'Which pin polarity resets a classic 8051 microcontroller?',
      options: ['Active-LOW', 'Active-HIGH for >= 2 machine cycles', 'Falling edge only', 'Open-drain pulse'],
      correctIndex: 1,
      explanation: 'Unlike 8085/8086 (active-LOW), 8051 RST (Pin 9) is active-HIGH and must stay high for at least 2 machine cycles.',
    ),
    QuizQuestion(
      id: 'q6',
      prompt: 'What bug occurs if you end an 8051 Interrupt Service Routine with RET instead of RETI?',
      options: [
        'PC jumps to 0000H',
        'The internal priority latch stays locked, blocking same/lower priority interrupts',
        'DPTR is cleared to zero',
        'EA# switches to 0 automatically',
      ],
      correctIndex: 1,
      explanation: 'RETI pops the return PC AND clears the active interrupt priority flip-flop. RET skips clearing that latch.',
    ),
    QuizQuestion(
      id: 'q7',
      prompt: 'How many T-states (oscillator periods) make 1 machine cycle on a classic 8051?',
      options: ['4', '6', '12', '16'],
      correctIndex: 2,
      explanation: 'A classic MCS-51 machine cycle has 6 states (S1–S6) of 2 clock phases each = 12 T-states (f_osc / 12).',
    ),
    QuizQuestion(
      id: 'q8',
      prompt: 'During a MOVX external RAM instruction, what happens to the ALE signal?',
      options: [
        'It stays permanently HIGH',
        'It pulses four times per cycle',
        'One of the two ALE pulses is skipped',
        'It switches to input mode',
      ],
      correctIndex: 2,
      explanation: 'Normally ALE pulses twice per machine cycle, but MOVX suppresses the 2nd ALE pulse during S4–S6.',
    ),
    QuizQuestion(
      id: 'q9',
      prompt: 'Which internal RAM range is bit-addressable (supports SETB/CLR/JB)?',
      options: ['00H–0FH', '10H–1FH', '20H–2FH', '30H–7FH'],
      correctIndex: 2,
      explanation: 'Bytes 20H–2FH contain 128 individually addressable bits (bit addresses 00H–7FH).',
    ),
    QuizQuestion(
      id: 'q10',
      prompt: 'On a ROMless 8031, how must Pin 31 (EA#) be wired?',
      options: ['Left floating', 'Tied LOW to GND', 'Connected to ALE', 'Connected to XTAL2'],
      correctIndex: 1,
      explanation: '8031 has no internal program ROM; tying EA# LOW forces all instruction fetches through external EPROM via PSEN#.',
    ),
    QuizQuestion(
      id: 'q11',
      prompt: 'Which rule identifies a bit-addressable SFR?',
      options: [
        'Address is odd',
        'Address is divisible by 8 (ends in 0H or 8H)',
        'Address is below 80H',
        'SFR is read-only',
      ],
      correctIndex: 1,
      explanation: 'Only SFRs whose byte address ends in 0H or 8H (e.g., P0=80H, TCON=88H, SCON=98H, IE=A8H, PSW=D0H) are bit-addressable.',
    ),
    QuizQuestion(
      id: 'q12',
      prompt: 'What is the maximum count before overflow of Timer 0 in Mode 0?',
      options: ['256 (8-bit)', '4096 (12-bit)', '8192 (13-bit)', '65536 (16-bit)'],
      correctIndex: 2,
      explanation: 'Mode 0 uses all 8 bits of THx plus the lower 5 bits of TLx, forming a 13-bit counter (2^13 = 8192).',
    ),
  ];
}
