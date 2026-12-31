import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Override sharedPreferencesProvider in main/tests.');
});

class AppSettingsState {
  const AppSettingsState({
    required this.themeMode,
    required this.defaultChipId,
    required this.defaultCrystalHz,
  });

  final ThemeMode themeMode;
  final String defaultChipId;
  final double defaultCrystalHz;

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    String? defaultChipId,
    double? defaultCrystalHz,
  }) =>
      AppSettingsState(
        themeMode: themeMode ?? this.themeMode,
        defaultChipId: defaultChipId ?? this.defaultChipId,
        defaultCrystalHz: defaultCrystalHz ?? this.defaultCrystalHz,
      );
}

class AppSettingsNotifier extends StateNotifier<AppSettingsState> {
  AppSettingsNotifier(this._prefs)
      : super(
          AppSettingsState(
            themeMode: _parseTheme(_prefs.getString(_themeKey)),
            defaultChipId: _prefs.getString(_chipKey) ?? '8051',
            defaultCrystalHz: _prefs.getDouble(_crystalKey) ?? 11059200,
          ),
        );

  static const _themeKey = 'ic80xx_theme_mode_v1';
  static const _chipKey = 'ic80xx_default_chip_v1';
  static const _crystalKey = 'ic80xx_default_crystal_hz_v1';

  final SharedPreferences _prefs;

  static ThemeMode _parseTheme(String? raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    await _prefs.setString(_themeKey, mode.name);
  }

  Future<void> setDefaultChip(String chipId) async {
    state = state.copyWith(defaultChipId: chipId);
    await _prefs.setString(_chipKey, chipId);
  }

  Future<void> setDefaultCrystal(double hz) async {
    final safe = hz.clamp(100000, 48000000).toDouble();
    state = state.copyWith(defaultCrystalHz: safe);
    await _prefs.setDouble(_crystalKey, safe);
  }
}

final appSettingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettingsState>(
  (ref) => AppSettingsNotifier(ref.watch(sharedPreferencesProvider)),
);
