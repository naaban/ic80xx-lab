import 'package:flutter_test/flutter_test.dart';
import 'package:ic80xx_lab/features/learn/domain/ic80xx_learn_data.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/ic80xx_calculators.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_bus_timing_engine.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_disassembler.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_intel_hex.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_interrupt_engine.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_uart_engine.dart';
import 'package:ic80xx_lab/features/simulator/domain/engine/mcs51_vm.dart';
import 'package:ic80xx_lab/features/simulator/domain/models/ic80xx_models.dart';
import 'package:ic80xx_lab/features/simulator/domain/models/virtual_bench_models.dart';

void main() {
  group('Senior EE Audit — ALU, PSW Flags & Stack Order', () {
    test('ADD signed overflow, carry, auxiliary carry, and even parity', () {
      final vm = Mcs51Vm();
      vm.loadSource('MOV A, #07FH\nADD A, #001H');
      vm.run();
      expect(vm.acc, 0x80);
      expect(vm.overflow, isTrue);
      expect(vm.auxCarry, isTrue);
      expect(vm.carry, isFalse);
      expect(vm.psw & 0x01, 1); // 0x80 has 1 set bit -> P=1

      vm.loadSource('MOV A, #080H\nADD A, #080H');
      vm.run();
      expect(vm.acc, 0x00);
      expect(vm.carry, isTrue);
      expect(vm.overflow, isTrue);
      expect(vm.auxCarry, isFalse);
      expect(vm.psw & 0x01, 0); // 0x00 has 0 set bits -> P=0
    });

    test('SUBB signed overflow and borrow propagation', () {
      final vm = Mcs51Vm();
      vm.loadSource('CLR C\nMOV A, #080H\nSUBB A, #001H');
      vm.run();
      expect(vm.acc, 0x7F);
      expect(vm.overflow, isTrue);
      expect(vm.carry, isFalse);

      vm.loadSource('SETB C\nMOV A, #005H\nSUBB A, #005H');
      vm.run();
      expect(vm.acc, 0xFF);
      expect(vm.carry, isTrue); // borrow out
    });

    test('DA A handles BCD 99 + 01 -> 00 with CY=1', () {
      final vm = Mcs51Vm();
      vm.loadSource('MOV A, #099H\nADD A, #001H\nDA A');
      vm.run();
      expect(vm.acc, 0x00);
      expect(vm.carry, isTrue);
    });

    test('DIV AB by zero sets OV=1 and CY=0 without crashing', () {
      final vm = Mcs51Vm();
      vm.loadSource('MOV A, #042H\nMOV B, #000H\nDIV AB');
      vm.run();
      expect(vm.overflow, isTrue);
      expect(vm.carry, isFalse);
      expect(vm.acc, 0x42);
    });

    test('MUL AB 0xFF * 0xFF = 0xFE01 (A=01, B=FE, OV=1, CY=0)', () {
      final vm = Mcs51Vm();
      vm.loadSource('MOV A, #0FFH\nMOV B, #0FFH\nMUL AB');
      vm.run();
      expect(vm.acc, 0x01);
      expect(vm.b, 0xFE);
      expect(vm.overflow, isTrue);
      expect(vm.carry, isFalse);
    });

    test('LCALL pushes PCL then PCH and Step Over lands at return address', () {
      final vm = Mcs51Vm();
      vm.loadSource('''
        ORG 0000H
        LCALL SUBR
        MOV A, #0AAH
        SJMP \$
        ORG 0100H
        SUBR:
        MOV B, #055H
        RET
      ''');
      final steps = vm.stepOver();
      expect(steps, greaterThanOrEqualTo(2));
      expect(vm.b, 0x55);
      expect(vm.pc, 0x0003); // right after 3-byte LCALL
      expect(vm.sp, 0x07);
    });

    test('8051 warns on SP > 7FH while 8052 permits upper-128B indirect RAM', () {
      final vm51 = Mcs51Vm(variant: Mcs51Variant.ic8051);
      vm51.loadSource('MOV SP, #085H');
      vm51.run();
      expect(vm51.warnings.any((w) => w.code == 'STACK_OVERFLOW'), isTrue);
      // Hardware reset P2=0xFF must not raise a false stepper coil fault
      expect(vm51.warnings.any((w) => w.code == 'STEPPER_FAULT'), isFalse);

      final vm52 = Mcs51Vm(variant: Mcs51Variant.ic8052);
      vm52.loadSource('MOV SP, #085H');
      vm52.run();
      expect(vm52.warnings.any((w) => w.code == 'STACK_OVERFLOW'), isFalse);
    });
  });

  group('Senior EE Audit — Coupled Timers, 4-bit LCD, UART & Interrupts', () {
    test('Timer 0 Mode 2 inside VM ticks, overflows, reloads TH0, and sets TF0', () {
      final vm = Mcs51Vm();
      vm.loadSource('''
        MOV TMOD, #002H
        MOV TH0, #0FEH
        MOV TL0, #0FEH
        SETB TR0
        NOP
        NOP
        NOP
      ''');
      vm.run();
      expect((vm.readSfr(Mcs51Sfr.tcon) & 0x20) != 0, isTrue); // TF0 set!
      expect(vm.readSfr(Mcs51Sfr.tl0), greaterThanOrEqualTo(0xFE));
    });

    test('HD44780 4-bit nibble mode decodes init + ASCII write accurately', () {
      final lcd = Hd44780Lcd(fourBitMode: true);
      void pulseByte4(int rs, int byteVal) {
        final hi = byteVal & 0xF0;
        final lo = (byteVal << 4) & 0xF0;
        lcd.updatePins(rs: rs, rw: 0, en: 1, data: hi);
        lcd.updatePins(rs: rs, rw: 0, en: 0, data: hi);
        lcd.updatePins(rs: rs, rw: 0, en: 1, data: lo);
        lcd.updatePins(rs: rs, rw: 0, en: 0, data: lo);
      }
      pulseByte4(0, 0x28); // 4-bit, 2-line
      pulseByte4(1, 0x4F); // 'O'
      pulseByte4(1, 0x4B); // 'K'
      expect(lcd.initialized, isTrue);
      expect(lcd.row1.startsWith('OK'), isTrue);
    });

    test('UART 11.0592 MHz: exact 0.00% error for 1200–9600 (SMOD=0) and 19200/57600 (SMOD=1)', () {
      for (final baud in [1200, 2400, 4800, 9600]) {
        final r = Mcs51UartEngine.solveMode1(crystalHz: 11059200, targetBaud: baud, smod: false);
        expect(r.errorPercent.abs(), lessThan(0.01), reason: 'baud=$baud');
      }
      // Classic 8051 datasheet rule: 19200 bps at 11.0592 MHz requires PCON.SMOD=1!
      final bad19k = Mcs51UartEngine.solveMode1(crystalHz: 11059200, targetBaud: 19200, smod: false);
      expect(bad19k.isFramingSafe, isFalse);
      for (final baud in [19200, 57600]) {
        final r = Mcs51UartEngine.solveMode1(crystalHz: 11059200, targetBaud: baud, smod: true);
        expect(r.errorPercent.abs(), lessThan(0.01), reason: 'baud=$baud (SMOD=1)');
      }
    });

    test('Equal-priority interrupts resolve by MCS-51 polling rank (INT0 > TF0)', () {
      const s = InterruptState(
        ie: 0x8F,
        ip: 0x00, // all equal priority
        pendingMask: 0x03, // INT0 + TF0 both pending
        activeStack: [],
        lastEvent: '',
        retWarning: false,
      );
      final after = Mcs51InterruptEngine.toggleIeBit(
        Mcs51InterruptEngine.toggleIeBit(s, 7),
        7,
      );
      expect(after.activeStack, ['INT0']);
    });

    test('Sparse Intel HEX at ORG 0100H preserves address & handles malformed input safely', () {
      final vm = Mcs51Vm();
      vm.loadSource('ORG 0100H\nMOV A, #07EH\nCPL A\nMOV P1, A\nSJMP \$');
      final hex = vm.exportIntelHex();
      expect(hex, contains(':07010000'));
      final res = vm.loadIntelHex(hex);
      expect(res.isValid, isTrue);
      final dis = Mcs51Disassembler.disassemble(res.memory);
      expect(dis.first.address, 0x0100);

      expect(Mcs51IntelHex.decode('GARBAGE').isValid, isFalse);
      expect(Mcs51IntelHex.decode(':02000000745535').isValid, isFalse); // missing EOF
    });

    test('Calculators guard extreme/zero inputs and validate RC reset timing', () {
      final goodRst = Ic80xxCalculators.solveResetAndCrystal(
        crystalHz: 11059200,
        resistorOhm: 10000,
        capacitorUf: 10,
        c1Pf: 33,
        c2Pf: 33,
      );
      expect(goodRst.meetsMinimumPulse, isTrue);
      expect(goodRst.pulseMsAboveThreshold, greaterThan(30));

      final tinyRst = Ic80xxCalculators.solveResetAndCrystal(
        crystalHz: 12000000,
        resistorOhm: 1000,
        capacitorUf: 0.01,
        c1Pf: 33,
        c2Pf: 33,
      );
      expect(tinyRst.meetsMinimumPulse, isFalse);

      final safeDelay = Ic80xxCalculators.solveDelayLoop(crystalHz: 0, targetMs: -5);
      expect(safeDelay.actualMs.isFinite, isTrue);

      final bus = Mcs51BusTimingEngine.generate(BusCycleMode.movxWrite);
      expect(bus.firstWhere((c) => c.name == 'WR#').levels.contains(0), isTrue);
      expect(bus.firstWhere((c) => c.name == 'PSEN#').levels.every((v) => v == 1), isTrue);
    });

    test('All 40 DIP-40 pins & variant differences are accurately defined', () {
      final p51 = Ic80xxLearnData.dip40Pins(Mcs51Variant.ic8051);
      final p52 = Ic80xxLearnData.dip40Pins(Mcs51Variant.ic8052);
      final p89 = Ic80xxLearnData.dip40Pins(Mcs51Variant.at89s51);
      final p31 = Ic80xxLearnData.dip40Pins(Mcs51Variant.ic8031);
      expect(p51.length, 40);
      expect(p52.first.altFunction, contains('T2'));
      expect(p89[5].altFunction, contains('MOSI'));
      expect(p31[30].description, contains('LOW'));
    });
  });
}
