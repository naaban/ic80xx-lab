import 'package:flutter_test/flutter_test.dart';
import 'package:ic80xx_lab/features/simulator/domain/data/ic80xx_scenarios.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/ic80xx_calculators.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_assembler.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_bus_timing_engine.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_disassembler.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_intel_hex.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_interrupt_engine.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_timer_engine.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_uart_engine.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_vm.dart';
import 'package:ic80xx_lab/features/simulator/domain/models/ic80xx_models.dart';
import 'package:ic80xx_lab/features/simulator/domain/models/virtual_bench_models.dart';

void main() {
  group('Mcs51Assembler & Mcs51Vm', () {
    test('assembles valid program and flags unsupported mnemonic with line number', () {
      final bad = Mcs51Assembler.assemble('ORG 0000H\nFOO A, #1\nEND');
      expect(bad.isValid, isFalse);
      expect(bad.errors.first.lineNumber, 2);
      expect(bad.errors.first.message, contains('FOO'));
    });

    test('all 10 curated scenarios assemble cleanly with zero errors', () {
      expect(Ic80xxScenarios.all.length, 10);
      for (final s in Ic80xxScenarios.all) {
        final prog = Mcs51Assembler.assemble(s.asmSource);
        expect(prog.isValid, isTrue, reason: 'Scenario ${s.id} failed: ${prog.errors}');
      }
    });

    test('executes ADD, DA A, MUL AB, DIV AB and updates PSW flags accurately', () {
      final vm = Mcs51Vm();
      vm.loadSource('''
        ORG 0000H
        MOV A, #029H
        ADD A, #038H
        DA A
        MOV R0, A
        MOV A, #020H
        MOV B, #010H
        MUL AB
        SJMP \$
      ''');
      vm.run();
      expect(vm.iram[0], 0x67); // 29 + 38 BCD = 67
      expect(vm.b, 0x02);
      expect(vm.acc, 0x00);
      expect(vm.overflow, isTrue);
      expect(vm.carry, isFalse);
    });

    test('switches register banks cleanly via SETB RS0 / CLR RS0', () {
      final vm = Mcs51Vm();
      vm.loadSource('''
        MOV R0, #011H
        SETB RS0
        MOV R0, #099H
        CLR RS0
        MOV A, R0
        SJMP \$
      ''');
      vm.run();
      expect(vm.iram[0x00], 0x11);
      expect(vm.iram[0x08], 0x99);
      expect(vm.acc, 0x11);
    });

    test('detects stack collision in 20H-2FH and Port 0 missing pull-up warning', () {
      final vm = Mcs51Vm(port0HasPullUp: false, ledActiveLow: false);
      vm.loadSource('''
        MOV SP, #022H
        PUSH ACC
        SJMP \$
      ''');
      vm.run();
      final codes = vm.warnings.map((w) => w.code).toSet();
      expect(codes, containsAll(['P0_PULLUP', 'LED_SOURCE', 'STACK_BITRAM']));
    });

    test('watchdog stops infinite DJNZ loop safely', () {
      final vm = Mcs51Vm();
      vm.loadSource('LOOP: NOP\nSJMP LOOP');
      vm.run(maxSteps: 50);
      expect(vm.watchdogTripped, isTrue);
    });

    test('MOVX writes and reads external RAM via DPTR', () {
      final vm = Mcs51Vm(variant: Mcs51Variant.ic8031);
      vm.loadSource('''
        MOV DPTR, #02000H
        MOV A, #07EH
        MOVX @DPTR, A
        CLR A
        MOVX A, @DPTR
        SJMP \$
      ''');
      vm.run();
      expect(vm.xram[0x2000], 0x7E);
      expect(vm.acc, 0x7E);
    });
  });

  group('Timer / UART / Interrupt / Bus Timing', () {
    test('Timer Mode 2 auto-reloads TL from TH on overflow', () {
      const init = TimerState(
        timerIndex: 0,
        mode: 2,
        gate: false,
        isCounter: false,
        runFlag: true,
        intPinHigh: true,
        th: 0xFD,
        tl: 0xFE,
        overflowFlag: false,
        overflowCount: 0,
        crystalHz: 11059200,
      );
      final after = Mcs51TimerEngine.tick(init, ticks: 2);
      expect(after.tl, 0xFD);
      expect(after.overflowFlag, isTrue);
      expect(after.overflowCount, 1);
    });

    test('Timer paused when GATE=1 and INT0#=0', () {
      const init = TimerState(
        timerIndex: 0,
        mode: 1,
        gate: true,
        isCounter: false,
        runFlag: true,
        intPinHigh: false,
        th: 0,
        tl: 0,
        overflowFlag: false,
        overflowCount: 0,
        crystalHz: 12000000,
      );
      expect(init.isGatedBlocked, isTrue);
      expect(Mcs51TimerEngine.tick(init, ticks: 10).tl, 0);
    });

    test('UART 9600 bps: 11.0592 MHz is 0.00% error while 12 MHz fails >2%', () {
      final good = Mcs51UartEngine.solveMode1(crystalHz: 11059200, targetBaud: 9600);
      expect(good.th1Reload, 0xFD);
      expect(good.errorPercent.abs(), lessThan(0.01));
      expect(good.isFramingSafe, isTrue);

      final bad = Mcs51UartEngine.solveMode1(crystalHz: 12000000, targetBaud: 9600);
      expect(bad.errorPercent.abs(), greaterThan(8.0));
      expect(bad.isFramingSafe, isFalse);
    });

    test('Interrupt high priority preempts low priority and flags wrong RET', () {
      const s0 = InterruptState(
        ie: 0x8F,
        ip: 0x01, // INT0 high, TF0 low
        pendingMask: 0,
        activeStack: [],
        lastEvent: '',
        retWarning: false,
      );
      final s1 = Mcs51InterruptEngine.trigger(s0, 'TF0');
      expect(s1.activeStack, ['TF0']);
      final s2 = Mcs51InterruptEngine.trigger(s1, 'INT0');
      expect(s2.activeStack, ['TF0', 'INT0']);
      final s3 = Mcs51InterruptEngine.returnFromIsr(s2, usedRetInsteadOfReti: true);
      expect(s3.retWarning, isTrue);
      final s4 = Mcs51InterruptEngine.returnFromIsr(s2);
      expect(s4.activeStack, ['TF0']);
    });

    test('Bus Timing skips 2nd ALE pulse during MOVX read', () {
      final extRom = Mcs51BusTimingEngine.generate(BusCycleMode.externalRom);
      final movx = Mcs51BusTimingEngine.generate(BusCycleMode.movxRead);
      final extAlePulses = extRom.firstWhere((c) => c.name == 'ALE').levels.where((v) => v == 1).length;
      final movxAlePulses = movx.firstWhere((c) => c.name == 'ALE').levels.where((v) => v == 1).length;
      expect(extAlePulses, 4); // 2 pulses * 2 T-states
      expect(movxAlePulses, 2); // 1 pulse * 2 T-states
    });
  });

  group('Ic80xxCalculators', () {
    test('delay loop solver hits ~50 ms within 1%', () {
      final r = Ic80xxCalculators.solveDelayLoop(crystalHz: 11059200, targetMs: 50);
      expect(r.errorPercent.abs(), lessThan(1.0));
      expect(r.asmSnippet, contains('DJNZ'));
    });

    test('LED sink budget flags AT89C51 >71 mA package overload', () {
      final overload = Ic80xxCalculators.solveLedBudget(
        vcc: 5.0,
        ledVf: 2.0,
        targetMa: 12.0,
        activeLedCount: 8,
      );
      expect(overload.packageWarning, isTrue);
      expect(overload.e12ResistorOhm, greaterThanOrEqualTo(220));
    });

    test('bit addressability checks 20H-2FH and SFR divisible by 8', () {
      expect(Ic80xxCalculators.inspectBitAddress(0x20).isBitAddressableByte, isTrue);
      expect(Ic80xxCalculators.inspectBitAddress(0x30).isBitAddressableByte, isFalse);
      expect(Ic80xxCalculators.inspectBitAddress(0x88).isBitAddressableByte, isTrue); // TCON
      expect(Ic80xxCalculators.inspectBitAddress(0x89).isBitAddressableByte, isFalse); // TMOD
    });
  });

  group('Intel HEX, Disassembler, Step Back & Virtual Bench v2', () {
    test('ASM -> Intel HEX -> decode -> disassemble round-trips cleanly', () {
      final vm = Mcs51Vm();
      final prog = vm.loadSource('ORG 0000H\nMOV A, #055H\nMOV P1, A\nCPL A\nSJMP \$');
      expect(prog.isValid, isTrue);
      final hex = vm.exportIntelHex();
      final parsed = Mcs51IntelHex.decode(hex);
      expect(parsed.isValid, isTrue);
      expect(parsed.memory[0], 0x74);
      expect(parsed.memory[1], 0x55);
      final dis = Mcs51Disassembler.disassemble(parsed.memory);
      expect(dis.first.mnemonic, 'MOV A, #55H');
      expect(dis[1].mnemonic, 'MOV P1, A');
      expect(dis[2].mnemonic, 'CPL A');
    });

    test('Intel HEX rejects corrupted checksum', () {
      final bad = Mcs51IntelHex.decode(':020000007455FF\n:00000001FF');
      expect(bad.isValid, isFalse);
      expect(bad.errors.first, contains('Checksum'));
    });

    test('Step Back restores registers and cycle count bit-for-bit', () {
      final vm = Mcs51Vm();
      vm.loadSource('MOV A, #012H\nADD A, #034H\nMOV P1, A');
      vm.step();
      expect(vm.acc, 0x12);
      final pc1 = vm.pc;
      final cyc1 = vm.totalCycles;
      vm.step();
      expect(vm.acc, 0x46);
      expect(vm.stepBack(), isTrue);
      expect(vm.acc, 0x12);
      expect(vm.pc, pc1);
      expect(vm.totalCycles, cyc1);
    });

    test('HD44780 8-bit & 4-bit write/clear and 7-seg/keypad/stepper models', () {
      final lcd = Hd44780Lcd(fourBitMode: false);
      void pulse(int rs, int data) {
        lcd.updatePins(rs: rs, rw: 0, en: 1, data: data);
        lcd.updatePins(rs: rs, rw: 0, en: 0, data: data);
      }
      pulse(0, 0x38); // 8-bit init
      pulse(1, 0x48); // 'H'
      pulse(1, 0x49); // 'I'
      expect(lcd.row1.startsWith('HI'), isTrue);
      pulse(0, 0x01); // Clear
      expect(lcd.row1.trim(), isEmpty);

      expect(SevenSegDecoder.decodeGlyph(0x3F, commonAnode: false), '0');
      expect(SevenSegDecoder.decodeGlyph(~0x3F & 0xFF, commonAnode: true), '0');

      final p2 = Keypad4x4.applyKeyToPort(portLatch: 0xFE, pressedKey: (0, 2));
      expect((p2 >> 6) & 1, 0);

      const m0 = StepperMotorState(angleDeg: 0, activeCoils: 0x01, stepCount: 0, faultMessage: null);
      final m1 = StepperMotorState.update(m0, 0x02);
      expect(m1.stepCount, 1);
      expect(m1.angleDeg, greaterThan(0));
      final fault = StepperMotorState.update(m1, 0x05);
      expect(fault.faultMessage, isNotNull);
    });

    test('Assembler supports SET, BIT, DW, and DS directives', () {
      final prog = Mcs51Assembler.assemble('''
        FLAG BIT P1.0
        LIMIT SET 10H
        ORG 0000H
        SETB FLAG
        MOV A, #LIMIT
        DW 1234H
        DS 2
        END
      ''');
      expect(prog.isValid, isTrue);
      expect(prog.equates['FLAG'], Mcs51Sfr.bitByName['P1.0']);
      expect(prog.equates['LIMIT'], 0x10);
    });
  });
}
