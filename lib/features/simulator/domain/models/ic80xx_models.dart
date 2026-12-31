import 'package:equatable/equatable.dart';

/// Supported MCS-51 variants in Phase 1.
enum Mcs51Variant {
  ic8051('8051', '8051 (HMOS)', 4, 128, 2, true),
  ic8052('8052', '8052', 8, 256, 3, true),
  at89s51('at89s51', 'AT89S51 (CMOS Flash)', 4, 128, 2, true),
  ic8031('8031', '8031 (ROMless)', 0, 128, 2, false);

  const Mcs51Variant(
    this.id,
    this.label,
    this.internalRomKb,
    this.internalRamBytes,
    this.timerCount,
    this.hasInternalRom,
  );

  final String id;
  final String label;
  final int internalRomKb;
  final int internalRamBytes;
  final int timerCount;
  final bool hasInternalRom;

  static Mcs51Variant fromId(String id) => values.firstWhere(
        (v) => v.id == id,
        orElse: () => Mcs51Variant.ic8051,
      );
}

/// Standard 8051 SFR byte addresses.
class Mcs51Sfr {
  Mcs51Sfr._();

  static const int p0 = 0x80;
  static const int sp = 0x81;
  static const int dpl = 0x82;
  static const int dph = 0x83;
  static const int pcon = 0x87;
  static const int tcon = 0x88;
  static const int tmod = 0x89;
  static const int tl0 = 0x8A;
  static const int tl1 = 0x8B;
  static const int th0 = 0x8C;
  static const int th1 = 0x8D;
  static const int p1 = 0x90;
  static const int scon = 0x98;
  static const int sbuf = 0x99;
  static const int p2 = 0xA0;
  static const int ie = 0xA8;
  static const int p3 = 0xB0;
  static const int ip = 0xB8;
  static const int psw = 0xD0;
  static const int acc = 0xE0;
  static const int b = 0xF0;

  static const Map<String, int> byName = {
    'P0': p0,
    'SP': sp,
    'DPL': dpl,
    'DPH': dph,
    'PCON': pcon,
    'TCON': tcon,
    'TMOD': tmod,
    'TL0': tl0,
    'TL1': tl1,
    'TH0': th0,
    'TH1': th1,
    'P1': p1,
    'SCON': scon,
    'SBUF': sbuf,
    'P2': p2,
    'IE': ie,
    'P3': p3,
    'IP': ip,
    'PSW': psw,
    'ACC': acc,
    'A': acc,
    'B': b,
  };

  static const Map<String, int> bitByName = {
    // PSW (0xD0)
    'CY': 0xD7, 'C': 0xD7, 'AC': 0xD6, 'F0': 0xD5,
    'RS1': 0xD4, 'RS0': 0xD3, 'OV': 0xD2, 'P': 0xD0,
    // TCON (0x88)
    'TF1': 0x8F, 'TR1': 0x8E, 'TF0': 0x8D, 'TR0': 0x8C,
    'IE1': 0x8B, 'IT1': 0x8A, 'IE0': 0x89, 'IT0': 0x88,
    // SCON (0x98)
    'SM0': 0x9F, 'SM1': 0x9E, 'SM2': 0x9D, 'REN': 0x9C,
    'TB8': 0x9B, 'RB8': 0x9A, 'TI': 0x99, 'RI': 0x98,
    // IE (0xA8)
    'EA': 0xAF, 'ET2': 0xAD, 'ES': 0xAC, 'ET1': 0xAB,
    'EX1': 0xAA, 'ET0': 0xA9, 'EX0': 0xA8,
    // IP (0xB8)
    'PT2': 0xBD, 'PS': 0xBC, 'PT1': 0xBB,
    'PX1': 0xBA, 'PT0': 0xB9, 'PX0': 0xB8,
    // Ports
    'P0.0': 0x80, 'P0.1': 0x81, 'P0.2': 0x82, 'P0.3': 0x83,
    'P0.4': 0x84, 'P0.5': 0x85, 'P0.6': 0x86, 'P0.7': 0x87,
    'P1.0': 0x90, 'P1.1': 0x91, 'P1.2': 0x92, 'P1.3': 0x93,
    'P1.4': 0x94, 'P1.5': 0x95, 'P1.6': 0x96, 'P1.7': 0x97,
    'P2.0': 0xA0, 'P2.1': 0xA1, 'P2.2': 0xA2, 'P2.3': 0xA3,
    'P2.4': 0xA4, 'P2.5': 0xA5, 'P2.6': 0xA6, 'P2.7': 0xA7,
    'P3.0': 0xB0, 'P3.1': 0xB1, 'P3.2': 0xB2, 'P3.3': 0xB3,
    'P3.4': 0xB4, 'P3.5': 0xB5, 'P3.6': 0xB6, 'P3.7': 0xB7,
  };
}

class AsmLineError extends Equatable {
  const AsmLineError(this.lineNumber, this.message);

  final int lineNumber;
  final String message;

  @override
  List<Object?> get props => [lineNumber, message];
}

class ParsedInstruction extends Equatable {
  const ParsedInstruction({
    required this.lineNumber,
    required this.address,
    required this.rawText,
    required this.mnemonic,
    required this.operands,
    required this.bytes,
    required this.machineCycles,
  });

  final int lineNumber;
  final int address;
  final String rawText;
  final String mnemonic;
  final List<String> operands;
  final int bytes;
  final int machineCycles;

  @override
  List<Object?> get props =>
      [lineNumber, address, rawText, mnemonic, operands, bytes, machineCycles];
}

class AssemblyProgram {
  const AssemblyProgram({
    required this.instructions,
    required this.labels,
    required this.equates,
    required this.dataTable,
    required this.errors,
  });

  final List<ParsedInstruction> instructions;
  final Map<String, int> labels;
  final Map<String, int> equates;
  final Map<int, int> dataTable;
  final List<AsmLineError> errors;

  bool get isValid => errors.isEmpty;
}

class HardwareWarning extends Equatable {
  const HardwareWarning({
    required this.code,
    required this.message,
    this.isFault = false,
  });

  final String code;
  final String message;
  final bool isFault;

  @override
  List<Object?> get props => [code, message, isFault];
}

class LabScenario extends Equatable {
  const LabScenario({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.isFaultDemo,
    required this.variant,
    required this.crystalHz,
    required this.ledActiveLow,
    required this.port0HasPullUp,
    required this.selectedLedPort,
    required this.asmSource,
    required this.learningNote,
  });

  final String id;
  final String title;
  final String category;
  final String description;
  final bool isFaultDemo;
  final Mcs51Variant variant;
  final double crystalHz;
  final bool ledActiveLow;
  final bool port0HasPullUp;
  final int selectedLedPort;
  final String asmSource;
  final String learningNote;

  @override
  List<Object?> get props => [id, title, isFaultDemo];
}

class SavedExperiment extends Equatable {
  const SavedExperiment({
    required this.id,
    required this.name,
    required this.notes,
    required this.variantId,
    required this.crystalHz,
    required this.asmSource,
    required this.savedAtIso,
  });

  final String id;
  final String name;
  final String notes;
  final String variantId;
  final double crystalHz;
  final String asmSource;
  final String savedAtIso;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'notes': notes,
        'variantId': variantId,
        'crystalHz': crystalHz,
        'asmSource': asmSource,
        'savedAtIso': savedAtIso,
      };

  factory SavedExperiment.fromJson(Map<String, dynamic> json) =>
      SavedExperiment(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? 'Untitled',
        notes: (json['notes'] as String?) ?? '',
        variantId: (json['variantId'] as String?) ?? '8051',
        crystalHz: (json['crystalHz'] as num?)?.toDouble() ?? 11059200,
        asmSource: (json['asmSource'] as String?) ?? '',
        savedAtIso: (json['savedAtIso'] as String?) ?? '',
      );

  @override
  List<Object?> get props => [id, name, variantId, crystalHz, asmSource];
}
