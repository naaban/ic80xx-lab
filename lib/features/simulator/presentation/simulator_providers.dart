import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/storage/app_settings_provider.dart';
import '../domain/data/ic80xx_scenarios.dart';
import '../domain/engine/mcs51_intel_hex.dart';
import '../domain/engine/mcs51_vm.dart';
import '../domain/models/ic80xx_models.dart';

class AsmLabState {
  const AsmLabState({
    required this.source,
    required this.revision,
    required this.selectedLedPort,
    required this.commonAnode7Seg,
    required this.activeScenarioTitle,
  });

  final String source;
  final int revision;
  final int selectedLedPort;
  final bool commonAnode7Seg;
  final String? activeScenarioTitle;

  AsmLabState copyWith({
    String? source,
    int? revision,
    int? selectedLedPort,
    bool? commonAnode7Seg,
    String? activeScenarioTitle,
  }) =>
      AsmLabState(
        source: source ?? this.source,
        revision: revision ?? this.revision,
        selectedLedPort: selectedLedPort ?? this.selectedLedPort,
        commonAnode7Seg: commonAnode7Seg ?? this.commonAnode7Seg,
        activeScenarioTitle: activeScenarioTitle ?? this.activeScenarioTitle,
      );
}

class AsmLabController extends StateNotifier<AsmLabState> {
  AsmLabController(AppSettingsState settings)
      : vm = Mcs51Vm(
          variant: Mcs51Variant.fromId(settings.defaultChipId),
          crystalHz: settings.defaultCrystalHz,
        ),
        super(
          AsmLabState(
            source: Ic80xxScenarios.all.first.asmSource,
            revision: 0,
            selectedLedPort: 1,
            commonAnode7Seg: true,
            activeScenarioTitle: Ic80xxScenarios.all.first.title,
          ),
        ) {
    vm.loadSource(state.source);
  }

  final Mcs51Vm vm;

  void _bump() => state = state.copyWith(revision: state.revision + 1);

  void assembleAndLoad(String source) {
    vm.loadSource(source);
    state = state.copyWith(source: source, revision: state.revision + 1);
  }

  IntelHexParseResult loadIntelHex(String hex) {
    final res = vm.loadIntelHex(hex);
    _bump();
    return res;
  }

  void loadScenario(LabScenario s) {
    vm.variant = s.variant;
    vm.crystalHz = s.crystalHz;
    vm.ledActiveLow = s.ledActiveLow;
    vm.port0HasPullUp = s.port0HasPullUp;
    vm.loadSource(s.asmSource);
    state = state.copyWith(
      source: s.asmSource,
      selectedLedPort: s.selectedLedPort,
      activeScenarioTitle: s.title,
      revision: state.revision + 1,
    );
  }

  void step() {
    vm.step();
    _bump();
  }

  void stepBack() {
    vm.stepBack();
    _bump();
  }

  void stepOver() {
    vm.stepOver();
    _bump();
  }

  void run({int maxSteps = 2000}) {
    vm.run(maxSteps: maxSteps);
    _bump();
  }

  void reset() {
    vm.reset();
    _bump();
  }

  void toggleBreakpoint(int lineNumber) {
    if (!vm.breakpoints.remove(lineNumber)) {
      vm.breakpoints.add(lineNumber);
    }
    _bump();
  }

  void toggleInputBit(int port, int bit) {
    final p = port.clamp(0, 3);
    vm.portInputMasks[p] ^= (1 << bit);
    _bump();
  }

  void setKeypadKey((int row, int col)? key) {
    vm.pressedKeypadKey = key;
    _bump();
  }

  void sendUartRx(String ascii) {
    for (final c in ascii.codeUnits) {
      vm.serialRxQueue.add(c & 0xFF);
    }
    if (ascii.isNotEmpty) {
      vm.sfr[Mcs51Sfr.scon - 0x80] |= 0x01; // Set RI flag
    }
    _bump();
  }

  void loadLcdDemoText() {
    vm.lcd.reset();
    vm.lcd.writeString('IC80XX Lab Ready', row: 0, col: 0);
    vm.lcd.writeString('HD44780 8/4-bit', row: 1, col: 0);
    _bump();
  }

  void clearLcd() {
    vm.lcd.reset();
    _bump();
  }

  void setLedPort(int port) {
    state = state.copyWith(selectedLedPort: port.clamp(0, 3));
  }

  void setLedActiveLow(bool activeLow) {
    vm.ledActiveLow = activeLow;
    vm.reset();
    _bump();
  }

  void setPort0PullUp(bool hasPullUp) {
    vm.port0HasPullUp = hasPullUp;
    vm.reset();
    _bump();
  }

  void toggleCommonAnode(bool commonAnode) {
    state = state.copyWith(commonAnode7Seg: commonAnode);
  }

  void setVariant(Mcs51Variant v) {
    vm.variant = v;
    vm.reset();
    _bump();
  }

  void setCrystal(double hz) {
    vm.crystalHz = hz;
    _bump();
  }
}

final asmLabProvider =
    StateNotifierProvider<AsmLabController, AsmLabState>((ref) {
  final settings = ref.read(appSettingsProvider);
  return AsmLabController(settings);
});

class SavedExperimentsNotifier extends StateNotifier<List<SavedExperiment>> {
  SavedExperimentsNotifier(this._prefs) : super(_load(_prefs));

  static const _storageKey = 'ic80xx_saved_experiments_v1';
  final SharedPreferences _prefs;

  static List<SavedExperiment> _load(SharedPreferences prefs) {
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(SavedExperiment.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(SavedExperiment exp) async {
    final next = [exp, ...state.where((e) => e.id != exp.id)];
    state = next;
    await _prefs.setString(
      _storageKey,
      jsonEncode(next.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> remove(String id) async {
    final next = state.where((e) => e.id != id).toList();
    state = next;
    await _prefs.setString(
      _storageKey,
      jsonEncode(next.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clearAll() async {
    state = const [];
    await _prefs.remove(_storageKey);
  }
}

final savedExperimentsProvider =
    StateNotifierProvider<SavedExperimentsNotifier, List<SavedExperiment>>(
  (ref) => SavedExperimentsNotifier(ref.watch(sharedPreferencesProvider)),
);

class QuizProgressNotifier extends StateNotifier<Map<String, bool>> {
  QuizProgressNotifier(this._prefs) : super(_load(_prefs));

  static const _key = 'ic80xx_quiz_progress_v1';
  final SharedPreferences _prefs;

  static Map<String, bool> _load(SharedPreferences prefs) {
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v == true));
    } catch (_) {
      return const {};
    }
  }

  Future<void> record(String questionId, bool correct) async {
    final next = {...state, questionId: correct};
    state = next;
    await _prefs.setString(_key, jsonEncode(next));
  }

  Future<void> clear() async {
    state = const {};
    await _prefs.remove(_key);
  }
}

final quizProgressProvider =
    StateNotifierProvider<QuizProgressNotifier, Map<String, bool>>(
  (ref) => QuizProgressNotifier(ref.watch(sharedPreferencesProvider)),
);
