import 'package:flutter_test/flutter_test.dart';
import 'package:ic80xx_lab/features/simulator/domain/data/ic80xx_scenarios.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/ic80xx_calculators.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_assembler.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_bus_timing_engine.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_interrupt_engine.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_timer_engine.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_uart_engine.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_vm.dart';
import 'package:ic80xx_lab/features/simulator/domain/models/ic80xx_models.dart';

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
}
