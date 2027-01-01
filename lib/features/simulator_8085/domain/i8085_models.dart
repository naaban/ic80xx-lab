import 'dart:typed_data';
import 'package:equatable/equatable.dart';

/// Intel 8085A status decoding row (`IO/M#`, `S1`, `S0`).
class I8085MachineCycleState extends Equatable {
  const I8085MachineCycleState({
    required this.name,
    required this.ioM,
    required this.s1,
    required this.s0,
    required this.description,
  });

  final String name;
  final int ioM;
  final int s1;
  final int s0;
  final String description;

  @override
  List<Object?> get props => [name, ioM, s1, s0, description];
}

class I8085InterruptType {
  const I8085InterruptType._();

  static const trap = 'TRAP';
  static const rst75 = 'RST 7.5';
  static const rst65 = 'RST 6.5';
  static const rst55 = 'RST 5.5';

  static const Map<String, int> vectors = {
    trap: 0x0024,
    rst75: 0x003C,
    rst65: 0x0034,
    rst55: 0x002C,
  };
}

class I8085Scenario {
  const I8085Scenario({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.source,
    this.isFaultDemo = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final String source;
  final bool isFaultDemo;
}

class I8085Scenarios {
  const I8085Scenarios._();

  static const List<I8085Scenario> all = [
    I8085Scenario(
      id: 'block_sum',
      title: '1. Array Sum (HL Pointer)',
      subtitle: 'Sums 4 bytes at 2050H using DCR loop & stores at 2060H',
      source: '''
ORG 2000H
LXI SP, 27FFH
LXI H, 2050H
MVI C, 04H
MVI A, 00H
LOOP: ADD M
INX H
DCR C
JNZ LOOP
STA 2060H
OUT 00H
HLT
ORG 2050H
DB 10H, 20H, 30H, 15H
''',
    ),
    I8085Scenario(
      id: 'dad_16bit',
      title: '2. 16-bit Add (DAD B)',
      subtitle: 'Shows DAD updates ONLY Carry (CY) flag',
      source: '''
ORG 2000H
LXI H, F000H
LXI B, 2345H
DAD B
SHLD 2050H
HLT
''',
    ),
    I8085Scenario(
      id: 'bcd_daa',
      title: '3. BCD Addition (DAA)',
      subtitle: '38 BCD + 47 BCD = 85 BCD using AC & CY adjust',
      source: '''
ORG 2000H
MVI A, 38H
ADI 47H
DAA
STA 2050H
OUT 00H
HLT
''',
    ),
    I8085Scenario(
      id: 'subroutine',
      title: '4. CALL / RET Subroutine',
      subtitle: 'Push return address onto SP stack, double A & return',
      source: '''
ORG 2000H
LXI SP, 27FFH
MVI A, 12H
CALL DOUBLE
OUT 00H
HLT
DOUBLE: ADD A
RET
''',
    ),
    I8085Scenario(
      id: 'sim_rim_sod',
      title: '5. SIM / RIM Interrupt Mask & SOD',
      subtitle: 'Enable RST 7.5, drive SOD=1, read mask back with RIM',
      source: '''
ORG 2000H
LXI SP, 27FFH
MVI A, CBH ; SOD=1, SOE=1, MSE=1, M7.5=0, M6.5=1, M5.5=1
SIM
RIM
OUT 00H
EI
HLT
''',
    ),
    I8085Scenario(
      id: 'inx_flag_trap',
      title: '6. Fault: INX/DCX Flag Trap',
      subtitle: 'Classic bug: DCX B does NOT set Zero (Z) flag!',
      isFaultDemo: true,
      source: '''
ORG 2000H
LXI B, 0002H
LOOP: DCX B
JNZ LOOP
HLT
''',
    ),
  ];
}

class I8085Snapshot {
  I8085Snapshot({
    required this.a,
    required this.b,
    required this.c,
    required this.d,
    required this.e,
    required this.h,
    required this.l,
    required this.f,
    required this.sp,
    required this.pc,
    required this.tStates,
    required this.halted,
    required this.interruptEnabled,
    required this.mask75,
    required this.mask65,
    required this.mask55,
    required this.pending75,
    required this.pending65,
    required this.pending55,
    required this.sid,
    required this.sod,
    required this.ioM,
    required this.s1,
    required this.s0,
    required this.memory,
    required this.ioPorts,
    required this.warnings,
    required this.lastAction,
  });

  final int a, b, c, d, e, h, l, f, sp, pc;
  final int tStates;
  final bool halted;
  final bool interruptEnabled;
  final bool mask75, mask65, mask55;
  final bool pending75, pending65, pending55;
  final bool sid, sod;
  final int ioM, s1, s0;
  final Uint8List memory;
  final Uint8List ioPorts;
  final List<String> warnings;
  final String lastAction;
}
