import '../models/ic80xx_models.dart';

class Ic80xxScenarios {
  const Ic80xxScenarios._();

  static const List<LabScenario> all = [
    LabScenario(
      id: 'led_sink_healthy',
      title: 'LED Blinker (Active-LOW Sink)',
      category: 'Ports & I/O',
      description: 'Toggles P1 with active-LOW LED sinking — proper 8051 drive technique.',
      isFaultDemo: false,
      variant: Mcs51Variant.ic8051,
      crystalHz: 11059200,
      ledActiveLow: true,
      port0HasPullUp: true,
      selectedLedPort: 1,
      asmSource: '''ORG 0000H
START:
    MOV A, #055H
    MOV P1, A
    CPL A
    MOV P1, A
    MOV A, #00FH
    MOV P1, A
    SJMP \$
END''',
      learningNote: 'Classic 8051 ports sink ~10–15 mA strongly (logic 0) but source very weakly (~150 µA). Always wire LEDs from VCC → resistor → LED → port pin.',
    ),
    LabScenario(
      id: 'led_source_fault',
      title: 'Fault: Active-HIGH Sourcing LED',
      category: 'Hardware Faults',
      description: 'Demonstrates why sourcing LEDs directly from quasi-bidirectional P1 glows dimly.',
      isFaultDemo: true,
      variant: Mcs51Variant.ic8051,
      crystalHz: 12000000,
      ledActiveLow: false,
      port0HasPullUp: true,
      selectedLedPort: 1,
      asmSource: '''ORG 0000H
    MOV P1, #0FFH ; tries to source LEDs
    MOV P1, #0AAH
    SJMP \$
END''',
      learningNote: 'Internal pull-ups on P1/P2/P3 are weak (~50 kΩ equivalent). Use active-LOW sinking or a buffer/transistor driver.',
    ),
    LabScenario(
      id: 'p0_missing_pullup',
      title: 'Fault: Port 0 Missing Pull-Up',
      category: 'Hardware Faults',
      description: 'Port 0 is true open-drain — writing 1 leaves pins floating without external 10 kΩ resistors.',
      isFaultDemo: true,
      variant: Mcs51Variant.ic8051,
      crystalHz: 12000000,
      ledActiveLow: true,
      port0HasPullUp: false,
      selectedLedPort: 0,
      asmSource: '''ORG 0000H
    MOV P0, #0AAH ; floats HIGH bits!
    MOV P0, #055H
    SJMP \$
END''',
      learningNote: 'Unlike P1–P3, Port 0 has NO internal pull-up when used as GPIO. Always fit an external 10 kΩ resistor network SIP.',
    ),
    LabScenario(
      id: 'uart_110592_clean',
      title: 'UART 9600 bps (11.0592 MHz)',
      category: 'Serial UART',
      description: 'Sends "OK" via SBUF with TH1=0xFD yielding 0.00% baud rate error.',
      isFaultDemo: false,
      variant: Mcs51Variant.at89s51,
      crystalHz: 11059200,
      ledActiveLow: true,
      port0HasPullUp: true,
      selectedLedPort: 1,
      asmSource: '''ORG 0000H
    MOV TMOD, #020H ; Timer1 Mode2 auto-reload
    MOV TH1, #0FDH  ; 9600 bps @ 11.0592 MHz
    MOV SCON, #050H ; Mode 1, REN=1
    SETB TR1
    MOV SBUF, #4FH  ; 'O'
    MOV SBUF, #4BH  ; 'K'
    SJMP \$
END''',
      learningNote: '11.0592 MHz divides cleanly by 12×32×9600 = 3, giving exact 0.00% framing error!',
    ),
    LabScenario(
      id: 'uart_12mhz_fault',
      title: 'Fault: UART 9600 bps @ 12 MHz',
      category: 'Hardware Faults',
      description: 'Shows why a 12 MHz crystal causes 8.51% baud error and corrupted serial frames.',
      isFaultDemo: true,
      variant: Mcs51Variant.ic8051,
      crystalHz: 12000000,
      ledActiveLow: true,
      port0HasPullUp: true,
      selectedLedPort: 1,
      asmSource: '''ORG 0000H
    MOV TMOD, #020H
    MOV TH1, #0FDH  ; gives 10417 bps (+8.5%!)
    MOV SCON, #050H
    SETB TR1
    MOV SBUF, #41H  ; 'A' (framing risk)
    SJMP \$
END''',
      learningNote: 'Open Lab → UART & Baud Lab to compare crystals side-by-side. Always keep |baud error| <= 2%.',
    ),
    LabScenario(
      id: 'bcd_da_add',
      title: 'BCD Arithmetic & DA A Adjust',
      category: 'ALU & PSW',
      description: 'Adds 0x29 + 0x38 in packed BCD and uses DA A to produce 0x67 with AC/CY updates.',
      isFaultDemo: false,
      variant: Mcs51Variant.ic8051,
      crystalHz: 12000000,
      ledActiveLow: true,
      port0HasPullUp: true,
      selectedLedPort: 1,
      asmSource: '''ORG 0000H
    MOV A, #029H
    ADD A, #038H
    DA A            ; decimal adjust -> 67H
    MOV P1, A
    SJMP \$
END''',
      learningNote: 'DA A relies on the Auxiliary Carry (AC) flag from ADD/ADDC — it does NOT work after SUBB.',
    ),
    LabScenario(
      id: 'stack_collision_fault',
      title: 'Fault: Stack Collision in 20H',
      category: 'Hardware Faults',
      description: 'Moving SP to 0x22 overwrites bit-addressable RAM (20H–2FH) on PUSH/LCALL.',
      isFaultDemo: true,
      variant: Mcs51Variant.ic8051,
      crystalHz: 12000000,
      ledActiveLow: true,
      port0HasPullUp: true,
      selectedLedPort: 1,
      asmSource: '''ORG 0000H
    MOV SP, #022H   ; dangerous! inside 20H-2FH
    MOV A, #0AAH
    PUSH ACC
    SETB 00H        ; corrupts stack slot!
    SJMP \$
END''',
      learningNote: 'By default SP resets to 07H so first PUSH hits 08H (Bank 1). Safe programs relocate SP to #030H or #050H.',
    ),
    LabScenario(
      id: 'bank_switch_context',
      title: 'Register Bank 0 ↔ Bank 1 Switch',
      category: 'ALU & PSW',
      description: 'Sets RS0 in PSW to switch active R0–R7 from 00H–07H to 08H–0FH without pushing.',
      isFaultDemo: false,
      variant: Mcs51Variant.ic8051,
      crystalHz: 12000000,
      ledActiveLow: true,
      port0HasPullUp: true,
      selectedLedPort: 1,
      asmSource: '''ORG 0000H
    MOV R0, #011H   ; Bank 0 (IRAM 00H)
    SETB RS0        ; Switch to Bank 1!
    MOV R0, #099H   ; Bank 1 (IRAM 08H)
    CLR RS0
    MOV A, R0       ; Still 11H!
    SJMP \$
END''',
      learningNote: 'ISRs use SETB RS0 to get fast context-switched registers without touching the stack.',
    ),
    LabScenario(
      id: 'mul_div_ov',
      title: 'MUL AB & DIV AB (OV Flag)',
      category: 'ALU & PSW',
      description: 'Demonstrates 4-cycle MUL/DIV and how OV flags product > 255 or divide-by-zero.',
      isFaultDemo: false,
      variant: Mcs51Variant.ic8051,
      crystalHz: 12000000,
      ledActiveLow: true,
      port0HasPullUp: true,
      selectedLedPort: 1,
      asmSource: '''ORG 0000H
    MOV A, #020H
    MOV B, #010H
    MUL AB          ; 0200H -> B=02, A=00, OV=1
    MOV A, #019H
    MOV B, #004H
    DIV AB          ; Q=06 in A, R=01 in B
    SJMP \$
END''',
      learningNote: 'MUL AB and DIV AB take 4 machine cycles (48 T-states) — the slowest instructions in the MCS-51 ISA.',
    ),
    LabScenario(
      id: 'romless_8031_movx',
      title: '8031 ROMless + MOVX External RAM',
      category: 'Bus & Memory',
      description: 'Writes and reads external SRAM at DPTR=0x2000 on a ROMless 8031 (EA#=0).',
      isFaultDemo: false,
      variant: Mcs51Variant.ic8031,
      crystalHz: 11059200,
      ledActiveLow: true,
      port0HasPullUp: true,
      selectedLedPort: 2,
      asmSource: '''ORG 0000H
    MOV DPTR, #02000H
    MOV A, #07EH
    MOVX @DPTR, A
    CLR A
    MOVX A, @DPTR
    MOV P2, A
    SJMP \$
END''',
      learningNote: 'Open Lab → Bus Timing Analyzer to see why MOVX skips the 2nd ALE pulse and asserts RD#/WR#.',
    ),
  ];
}
