import 'package:flutter_test/flutter_test.dart';
import 'package:ic80xx_lab/features/learn/domain/i8253_learn_data.dart';
import 'package:ic80xx_lab/features/simulator_8253/domain/i8253_engine.dart';

void main() {
  group('I8253Engine & DIP-24 Pinout (Senior-EE Datasheet Checks)', () {
    test('buildControlWord & decodeControlWord round-trip Counter 0 Mode 3 LSB+MSB', () {
      final cw = I8253Engine.buildControlWord(
        counterSelect: 0,
        rwMode: 3,
        mode: 3,
        bcd: false,
      );
      expect(cw, 0x36); // 00 11 011 0
      final d = I8253Engine.decodeControlWord(cw);
      expect(d.counterSelect, 0);
      expect(d.rwMode, 3);
      expect(d.mode, 3);
      expect(d.bcd, isFalse);
      expect(d.warning, isNull);
    });

    test('mode 6/7 alias to 2/3 and SC=11 warns 8253 vs 8254 Read-Back', () {
      expect(I8253Engine.decodeControlWord(0x0C).mode, 2); // M=110 -> Mode 2
      expect(I8253Engine.decodeControlWord(0x0E).mode, 3); // M=111 -> Mode 3
      final sc3 = I8253Engine.decodeControlWord(0xC0);
      expect(sc3.counterSelect, 3);
      expect(sc3.warning, contains('Read-Back'));
    });

    test('effectiveCount maps 0000 to 65536 (binary) and 10000 (BCD)', () {
      expect(I8253Engine.effectiveCount(0, bcd: false), 65536);
      expect(I8253Engine.effectiveCount(0, bcd: true), 10000);
      expect(I8253Engine.effectiveCount(100, bcd: false), 100);
    });

    test('outputFrequencyHz computes classic PC PIT 18.2 Hz tick accurately', () {
      final hz = I8253Engine.outputFrequencyHz(
        clkHz: 1193182,
        loadValue: 0, // 65536
        bcd: false,
      );
      expect(hz, closeTo(18.2065, 0.01));
    });

    test('Mode 3 square wave gives 50% for even N and (N+1)/2 HIGH for odd N', () {
      final even = I8253Engine.mode3Duty(4);
      expect((even.highCycles, even.lowCycles), (2, 2));
      expect(even.dutyPct, closeTo(50.0, 0.01));

      final odd = I8253Engine.mode3Duty(5);
      expect((odd.highCycles, odd.lowCycles), (3, 2));
      expect(odd.dutyPct, closeTo(60.0, 0.01));
    });

    test('simulateWaveform produces accurate Mode 0, 2, 3, and 4 patterns', () {
      expect(I8253Engine.simulateWaveform(mode: 0, countN: 3, samples: 6), [0, 0, 0, 1, 1, 1]);
      expect(I8253Engine.simulateWaveform(mode: 2, countN: 3, samples: 6), [1, 1, 0, 1, 1, 0]);
      expect(I8253Engine.simulateWaveform(mode: 3, countN: 5, samples: 5), [1, 1, 1, 0, 0]);
      expect(I8253Engine.simulateWaveform(mode: 4, countN: 3, samples: 6), [1, 1, 1, 0, 1, 1]);
    });

    test('DIP-24 pinout has exactly 24 pins with GND=12 and VCC=24', () {
      const pins = I8253LearnData.dip24Pins;
      expect(pins.length, 24);
      expect(pins.map((p) => p.number).toList(), List.generate(24, (i) => i + 1));
      expect(pins.firstWhere((p) => p.number == 12).name, 'GND');
      expect(pins.firstWhere((p) => p.number == 21).name, 'CS#');
      expect(pins.firstWhere((p) => p.number == 24).name, 'VCC');
    });
  });
}
