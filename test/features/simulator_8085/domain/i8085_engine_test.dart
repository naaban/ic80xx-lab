import 'package:flutter_test/flutter_test.dart';
import 'package:ic80xx_lab/features/learn/domain/i8085_learn_data.dart';
import 'package:ic80xx_lab/features/simulator_8085/domain/i8085_assembler.dart';
import 'package:ic80xx_lab/features/simulator_8085/domain/i8085_models.dart';
import 'package:ic80xx_lab/features/simulator_8085/domain/i8085_vm.dart';

void main() {
  group('I8085Assembler & I8085Vm (Senior-EE Datasheet Checks)', () {
    test('all 6 curated 8085A scenarios assemble with zero errors', () {
      for (final s in I8085Scenarios.all) {
        final res = I8085Assembler.assemble(s.source);
        expect(res.isSuccess, isTrue, reason: '${s.id}: ${res.errors}');
        expect(res.memory, isNotEmpty);
      }
    });

    test('Array sum scenario computes 10H+20H+30H+15H = 75H and writes OUT 00H', () {
      final res = I8085Assembler.assemble(I8085Scenarios.all[0].source);
      final vm = I8085Vm()..loadAssembly(res);
      vm.runUntilHalt();
      expect(vm.halted, isTrue);
      expect(vm.a, 0x75);
      expect(vm.memory[0x2060], 0x75);
      expect(vm.ioPorts[0], 0x75);
      expect(vm.warnings, isEmpty);
    });

    test('DAD updates ONLY Carry (CY) and preserves S, Z, AC, P', () {
      final asm = I8085Assembler.assemble('''
ORG 2000H
MVI A, 00H
ORA A
LXI H, F000H
LXI B, 2345H
DAD B
HLT
''');
      final vm = I8085Vm()..loadAssembly(asm);
      vm.runUntilHalt();
      expect(vm.hl, 0x1345);
      expect(vm.carryFlag, isTrue);
      expect(vm.zeroFlag, isTrue); // Preserved from ORA A on 00H!
      expect(vm.parityFlag, isTrue);
      expect(vm.signFlag, isFalse);
    });

    test('INR and DCR preserve Carry (CY) flag', () {
      final asm = I8085Assembler.assemble('''
ORG 2000H
STC
MVI B, FFH
INR B
DCR B
HLT
''');
      final vm = I8085Vm()..loadAssembly(asm);
      vm.runUntilHalt();
      expect(vm.b, 0xFF);
      expect(vm.carryFlag, isTrue); // Still 1 from STC!
    });

    test('INX/DCX do NOT affect flags and trigger flag-trap warning before JNZ', () {
      final asm = I8085Assembler.assemble(I8085Scenarios.all[5].source);
      final vm = I8085Vm()..loadAssembly(asm);
      vm.step(); // LXI B, 0002H
      vm.step(); // DCX B -> BC=0001H, flags unchanged
      vm.step(); // JNZ LOOP -> warns!
      expect(vm.bc, 0x0001);
      expect(vm.warnings.any((w) => w.contains('INX/DCX does NOT modify')), isTrue);
    });

    test('DAA adjusts packed BCD 38H + 47H -> 85H', () {
      final asm = I8085Assembler.assemble(I8085Scenarios.all[2].source);
      final vm = I8085Vm()..loadAssembly(asm);
      vm.runUntilHalt();
      expect(vm.a, 0x85);
      expect(vm.memory[0x2050], 0x85);
      expect(vm.carryFlag, isFalse);
    });

    test('CALL/RET push/pop return address cleanly on initialized SP', () {
      final asm = I8085Assembler.assemble(I8085Scenarios.all[3].source);
      final vm = I8085Vm()..loadAssembly(asm);
      vm.runUntilHalt();
      expect(vm.a, 0x24);
      expect(vm.ioPorts[0], 0x24);
      expect(vm.sp, 0x27FF);
    });

    test('SIM/RIM sets masks, drives SOD, and reads back SID on A.7', () {
      final asm = I8085Assembler.assemble('''
ORG 2000H
LXI SP, 27FFH
MVI A, CBH
SIM
RIM
EI
HLT
''');
      final vm = I8085Vm()..loadAssembly(asm);
      vm.sid = true;
      vm.runUntilHalt();
      expect(vm.sod, isTrue);
      expect(vm.mask75, isFalse);
      expect(vm.mask65, isTrue);
      expect(vm.mask55, isTrue);
      expect(vm.interruptEnabled, isTrue);
      // RIM captured: SID=1 (0x80) | M6.5=1 (0x02) | M5.5=1 (0x01) = 0x83
      expect(vm.a, 0x83);
    });

    test('TRAP is non-maskable (0024H); RST 7.5 respects EI/mask', () {
      final asm = I8085Assembler.assemble('''
ORG 2000H
LXI SP, 27FFH
DI
NOP
''');
      final vm = I8085Vm()..loadAssembly(asm);
      vm.step(); // LXI SP
      vm.step(); // DI
      expect(vm.triggerInterrupt(I8085InterruptType.rst75), isFalse);
      expect(vm.pending75, isTrue);
      expect(vm.triggerInterrupt(I8085InterruptType.trap), isTrue);
      expect(vm.pc, 0x0024);
    });

    test('Step Back restores registers, flags, PC, and T-states', () {
      final asm = I8085Assembler.assemble('''
ORG 2000H
MVI A, 55H
ADI 0AH
HLT
''');
      final vm = I8085Vm()..loadAssembly(asm);
      vm.step();
      final pcAfterFirst = vm.pc;
      final tAfterFirst = vm.tStates;
      vm.step();
      expect(vm.a, 0x5F);
      expect(vm.stepBack(), isTrue);
      expect(vm.a, 0x55);
      expect(vm.pc, pcAfterFirst);
      expect(vm.tStates, tAfterFirst);
    });

    test('Intel HEX export ends with EOF record & disassembler decodes opcodes', () {
      final asm = I8085Assembler.assemble('''
ORG 2000H
LXI H, 2050H
MOV A, M
OUT 01H
HLT
''');
      final vm = I8085Vm()..loadAssembly(asm);
      expect(vm.exportIntelHex(), contains(':00000001FF'));
      expect(I8085Disassembler.decodeAt(vm.memory, 0x2000).mnemonic, 'LXI H, 2050H');
      expect(I8085Disassembler.decodeAt(vm.memory, 0x2003).mnemonic, 'MOV A, M');
      expect(I8085Disassembler.decodeAt(vm.memory, 0x2004).mnemonic, 'OUT 01H');
      expect(I8085Disassembler.decodeAt(vm.memory, 0x2006).mnemonic, 'HLT');
    });

    test('DIP-40 pinout has exactly 40 pins (1..40) with key 8085A signals', () {
      const pins = I8085LearnData.dip40Pins;
      expect(pins.length, 40);
      expect(pins.map((p) => p.number).toList(), List.generate(40, (i) => i + 1));
      expect(pins.firstWhere((p) => p.number == 6).name, 'TRAP');
      expect(pins.firstWhere((p) => p.number == 20).name, 'VSS');
      expect(pins.firstWhere((p) => p.number == 30).name, 'ALE');
      expect(pins.firstWhere((p) => p.number == 34).name, 'IO/M#');
      expect(pins.firstWhere((p) => p.number == 36).name, 'RESET IN#');
      expect(pins.firstWhere((p) => p.number == 36).isActiveLow, isTrue);
      expect(pins.firstWhere((p) => p.number == 40).name, 'VCC');
    });

    test('IO/M#, S1, S0 machine cycle table covers all 7 core states', () {
      expect(I8085LearnData.machineCycles.length, 7);
      final fetch = I8085LearnData.machineCycles.first;
      expect((fetch.ioM, fetch.s1, fetch.s0), (0, 1, 1));
    });
  });
}
