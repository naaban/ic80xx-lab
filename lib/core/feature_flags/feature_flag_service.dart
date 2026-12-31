import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'feature_flags.dart';
import 'router_config.dart';

class FeatureFlagService extends ChangeNotifier {
  FeatureFlagService._();

  static final FeatureFlagService instance = FeatureFlagService._();
  static const String overridesKey = 'ic80xx_feature_flags_override_v1';

  FeatureFlagConfig? _config;
  RouterConfigRegistry _router = RouterConfigRegistry.defaults();
  String _activeEnvironment = 'development';
  final Map<String, bool> _overrides = {};
  SharedPreferences? _prefs;

  FeatureFlagConfig get config => _config!;
  bool get isInitialized => _config != null;
  RouterConfigRegistry get router => _router;
  String get activeEnvironment => _activeEnvironment;
  Map<String, bool> get overrides => Map.unmodifiable(_overrides);

  static String resolveEnvironmentName({bool? releaseModeOverride}) {
    const defined = String.fromEnvironment('APP_ENV', defaultValue: '');
    if (defined == 'production' || defined == 'development') return defined;
    final isRelease = releaseModeOverride ?? kReleaseMode;
    return isRelease ? 'production' : 'development';
  }

  Future<void> initialize({
    SharedPreferences? prefs,
    String? environmentOverride,
  }) async {
    _prefs = prefs;
    _activeEnvironment = environmentOverride ?? resolveEnvironmentName();
    final baseRaw = await rootBundle.loadString('assets/config/all.json');
    final envRaw = await rootBundle
        .loadString('assets/config/$_activeEnvironment.json');
    final routerRaw = await rootBundle.loadString('assets/config/router.json');
    loadFromJsonStrings(
      baseJson: baseRaw,
      envJson: envRaw,
      routerJson: routerRaw,
      environment: _activeEnvironment,
    );
    _restoreOverrides();
  }

  void loadFromJsonStrings({
    required String baseJson,
    required String envJson,
    required String routerJson,
    String environment = 'development',
  }) {
    final bundle = AppConfigBundle.fromJsonStrings(
      baseJson: baseJson,
      envJson: envJson,
      routerJson: routerJson,
    );
    _config = bundle.config;
    _router = bundle.router;
    _activeEnvironment = environment;
    notifyListeners();
  }

  void _restoreOverrides() {
    _overrides.clear();
    final raw = _prefs?.getString(overridesKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      for (final entry in decoded.entries) {
        if (entry.value is bool) _overrides[entry.key] = entry.value as bool;
      }
    } catch (_) {
      // Ignore corrupt local overrides.
    }
    notifyListeners();
  }

  Future<void> setEnabled(String id, bool enabled) async {
    _overrides[id] = enabled;
    await _prefs?.setString(overridesKey, jsonEncode(_overrides));
    notifyListeners();
  }

  Future<void> resetOverrides() async {
    _overrides.clear();
    await _prefs?.remove(overridesKey);
    notifyListeners();
  }

  bool isChipEnabled(String chipId) {
    final cfg = _config;
    if (cfg == null) return true;
    final overrideKey = 'chip:$chipId';
    if (_overrides.containsKey(overrideKey)) return _overrides[overrideKey]!;
    for (final chip in cfg.chips) {
      if (chip.id == chipId) return chip.enabled;
    }
    return false;
  }

  List<ChipFlagConfig> get enabledChips {
    final cfg = _config;
    if (cfg == null) return const [];
    return cfg.chips.where((c) => isChipEnabled(c.id)).toList();
  }

  bool isEnabled(String id) {
    final cfg = _config;
    if (cfg == null) return true;
    final parsed = FeatureId.parse(id);

    final category = _findCategory(parsed.feature);
    if (category != null) {
      return _overrides[category.id] ?? category.enabled;
    }

    final tool = _findFeature(parsed.feature);
    if (tool == null) {
      return _overrides[parsed.canonical] ?? true;
    }

    final parentCat = _findCategory(tool.category);
    if (parentCat != null && !(_overrides[parentCat.id] ?? parentCat.enabled)) {
      return false;
    }

    final toolEnabled = _overrides[tool.id] ?? tool.enabled;
    if (!toolEnabled) return false;
    if (!parsed.isSubFeature) return true;

    final sub = tool.subFeatures[parsed.subFeature];
    final subDefault = sub?.enabled ?? true;
    return _overrides[parsed.canonical] ?? subDefault;
  }

  bool isSubFeatureEnabled(String featureId, String subKey) =>
      isEnabled('$featureId:$subKey');

  String resolveRoute(String id) => _router.pathFor(id);

  CategoryFlagConfig? _findCategory(String id) {
    for (final c in _config?.categories ?? const <CategoryFlagConfig>[]) {
      if (c.id == id) return c;
    }
    return null;
  }

  ToolFeatureFlag? _findFeature(String id) {
    for (final f in _config?.features ?? const <ToolFeatureFlag>[]) {
      if (f.id == id) return f;
    }
    return null;
  }

  List<ToolFeatureFlag> featuresForCategory(String categoryId) {
    final cfg = _config;
    if (cfg == null) return const [];
    return cfg.features
        .where((f) => f.category == categoryId && isEnabled(f.id))
        .toList();
  }
}
