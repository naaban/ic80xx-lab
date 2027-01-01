import 'package:flutter_test/flutter_test.dart';
import 'package:ic80xx_lab/features/learn/domain/i8255_learn_data.dart';
import 'package:ic80xx_lab/features/simulator_8255/domain/i8255_engine.dart';

void main() {
  group('I8255Engine & Pinout (Senior-EE Datasheet Checks)', () {
    test('RESET sets control word to 9BH (all ports Mode 0 Input)', () {
      final s = I8255State.reset();
      expect(s.controlWord, 0x9B);
      expect(s.groupAMode, 0);
      expect(s.groupBMode, 0);
      expect(s.portAIsInput, isTrue);
      expect(s.portBIsInput, isTrue);
      expect(s.portCUpperIsInput, isTrue);
      expect(s.portCLowerIsInput, isTrue);
    });

    test('buildIoControlWord encodes 80H (all output) and 9BH (all input)', () {
      expect(
        I8255Engine.buildIoControlWord(
          groupAMode: 0,
          portAInput: false,
          portCUpperInput: false,
          groupBMode: 0,
          portBInput: false,
          portCLowerInput: false,
        ),
        0x80,
      );
      expect(
        I8255Engine.buildIoControlWord(
          groupAMode: 0,
          portAInput: true,
          portCUpperInput: true,
          groupBMode: 0,
          portBInput: true,
          portCLowerInput: true,
        ),
        0x9B,
      );
    });

    test('Mode 2 sets Group A bidirectional and warns about PC3–PC7 handshaking', () {
      final cw = I8255Engine.buildIoControlWord(
        groupAMode: 2,
        portAInput: false,
        portCUpperInput: false,
        groupBMode: 0,
        portBInput: false,
        portCLowerInput: false,
      );
      final s = I8255Engine.writeControlWord(I8255State.reset(), cw);
      expect(s.groupAMode, 2);
      expect(s.portAIsBidirectional, isTrue);
      expect(s.portADirectionLabel, 'BI-DIR');
      expect(s.warning, contains('PC3–PC7'));
    });

    test('Port C split direction label reports PCU and PCL independently', () {
      final cw = I8255Engine.buildIoControlWord(
        groupAMode: 0,
        portAInput: false,
        portCUpperInput: true,
        groupBMode: 0,
        portBInput: false,
        portCLowerInput: false,
      );
      final s = I8255Engine.writeControlWord(I8255State.reset(), cw);
      expect(s.portCDirectionLabel, 'PCU:IN/PCL:OUT');
    });

    test('I/O Mode Set clears output latches to 00H', () {
      var s = I8255Engine.writeControlWord(I8255State.reset(), 0x80);
      s = I8255Engine.writePort(s, 0, 0xAA);
      expect(s.portA, 0xAA);
      s = I8255Engine.writeControlWord(s, 0x80);
      expect(s.portA, 0x00);
    });

    test('BSR mode (D7=0) sets/resets single Port C bits without altering I/O CW', () {
      var s = I8255Engine.writeControlWord(I8255State.reset(), 0x80);
      s = I8255Engine.writeControlWord(
        s,
        I8255Engine.buildBsrControlWord(bit: 5, setHigh: true),
      );
      expect(s.controlWord, 0x80);
      expect(s.portC, 0x20);
      s = I8255Engine.writeControlWord(
        s,
        I8255Engine.buildBsrControlWord(bit: 5, setHigh: false),
      );
      expect(s.portC, 0x00);
    });

    test('BSR on Input-configured Port C warns that pin stays high-Z', () {
      final s = I8255Engine.writeControlWord(
        I8255State.reset(), // PC all input
        I8255Engine.buildBsrControlWord(bit: 2, setHigh: true),
      );
      expect(s.warning, contains('high-Z'));
    });

    test('Reading Control Register flags write-only illegal condition', () {
      final s = I8255Engine.readControlRegisterWarning(I8255State.reset());
      expect(s.warning, contains('WRITE-ONLY'));
    });

    test('DIP-40 pinout has 40 pins with VCC on pin 26 and GND on pin 7', () {
      const pins = I8255LearnData.dip40Pins;
      expect(pins.length, 40);
      expect(pins.map((p) => p.number).toList(), List.generate(40, (i) => i + 1));
      expect(pins.firstWhere((p) => p.number == 7).name, 'GND');
      expect(pins.firstWhere((p) => p.number == 26).name, 'VCC');
      expect(pins.firstWhere((p) => p.number == 35).name, 'RESET');
      expect(pins.firstWhere((p) => p.number == 35).isActiveLow, isFalse);
      expect(pins.firstWhere((p) => p.number == 6).name, 'CS#');
      expect(pins.firstWhere((p) => p.number == 6).isActiveLow, isTrue);
    });
  });
}
