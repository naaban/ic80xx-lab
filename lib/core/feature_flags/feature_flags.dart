import 'dart:convert';
import 'package:equatable/equatable.dart';

/// Unified identifier supporting both top-level (`asm_debugger`) and
/// colon-qualified sub-features (`asm_debugger:virtualBench`).
class FeatureId extends Equatable {
  const FeatureId({required this.feature, this.subFeature});

  final String feature;
  final String? subFeature;

  bool get isSubFeature => subFeature != null && subFeature!.isNotEmpty;

  String get canonical => isSubFeature ? '$feature:$subFeature' : feature;

  static FeatureId parse(String raw) {
    final trimmed = raw.trim();
    final idx = trimmed.indexOf(':');
    if (idx <= 0 || idx == trimmed.length - 1) {
      return FeatureId(feature: trimmed);
    }
    return FeatureId(
      feature: trimmed.substring(0, idx),
      subFeature: trimmed.substring(idx + 1),
    );
  }

  @override
  List<Object?> get props => [feature, subFeature];
}

class AppMetaConfig extends Equatable {
  const AppMetaConfig({
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.androidAppId,
  });

  final String name;
  final String subtitle;
  final String icon;
  final String androidAppId;

  factory AppMetaConfig.fromJson(Map<String, dynamic> json) => AppMetaConfig(
        name: (json['name'] as String?) ?? '80xx IC Lab',
        subtitle: (json['subtitle'] as String?) ?? '',
        icon: (json['icon'] as String?) ?? 'memory',
        androidAppId:
            (json['androidAppId'] as String?) ?? 'com.nortons.a8051microcontroller',
      );

  @override
  List<Object?> get props => [name, subtitle, icon, androidAppId];
}

class ShellDestinationConfig extends Equatable {
  const ShellDestinationConfig({
    required this.id,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.order,
    required this.enabled,
  });

  final String id;
  final String label;
  final String icon;
  final String selectedIcon;
  final int order;
  final bool enabled;

  factory ShellDestinationConfig.fromJson(Map<String, dynamic> json) =>
      ShellDestinationConfig(
        id: (json['id'] as String?) ?? '',
        label: (json['label'] as String?) ?? '',
        icon: (json['icon'] as String?) ?? 'circle_outlined',
        selectedIcon: (json['selectedIcon'] as String?) ?? 'circle',
        order: (json['order'] as num?)?.toInt() ?? 0,
        enabled: (json['enabled'] as bool?) ?? true,
      );

  @override
  List<Object?> get props => [id, label, icon, selectedIcon, order, enabled];
}

class ShellConfig extends Equatable {
  const ShellConfig({required this.destinations});

  final List<ShellDestinationConfig> destinations;

  factory ShellConfig.fromJson(Map<String, dynamic> json) {
    final list = (json['destinations'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ShellDestinationConfig.fromJson)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return ShellConfig(destinations: list);
  }

  @override
  List<Object?> get props => [destinations];
}

class LayoutFlagConfig extends Equatable {
  const LayoutFlagConfig({
    required this.homeModeColumnsXs,
    required this.homeModeColumnsMd,
    required this.learnGridColumnsXs,
    required this.learnGridColumnsMd,
    required this.showHeroChip,
    required this.showProgressCard,
    required this.showFeaturedScenarios,
    required this.showSavedPreview,
  });

  final int homeModeColumnsXs;
  final int homeModeColumnsMd;
  final int learnGridColumnsXs;
  final int learnGridColumnsMd;
  final bool showHeroChip;
  final bool showProgressCard;
  final bool showFeaturedScenarios;
  final bool showSavedPreview;

  factory LayoutFlagConfig.fromJson(Map<String, dynamic> json) =>
      LayoutFlagConfig(
        homeModeColumnsXs: (json['homeModeColumnsXs'] as num?)?.toInt() ?? 2,
        homeModeColumnsMd: (json['homeModeColumnsMd'] as num?)?.toInt() ?? 4,
        learnGridColumnsXs: (json['learnGridColumnsXs'] as num?)?.toInt() ?? 2,
        learnGridColumnsMd: (json['learnGridColumnsMd'] as num?)?.toInt() ?? 3,
        showHeroChip: (json['showHeroChip'] as bool?) ?? true,
        showProgressCard: (json['showProgressCard'] as bool?) ?? true,
        showFeaturedScenarios: (json['showFeaturedScenarios'] as bool?) ?? true,
        showSavedPreview: (json['showSavedPreview'] as bool?) ?? true,
      );

  @override
  List<Object?> get props => [
        homeModeColumnsXs,
        homeModeColumnsMd,
        learnGridColumnsXs,
        learnGridColumnsMd,
        showHeroChip,
        showProgressCard,
        showFeaturedScenarios,
        showSavedPreview,
      ];
}

class ChipFlagConfig extends Equatable {
  const ChipFlagConfig({
    required this.id,
    required this.name,
    required this.family,
    required this.packageType,
    required this.romKb,
    required this.ramBytes,
    required this.timers,
    required this.enabled,
    required this.phase,
  });

  final String id;
  final String name;
  final String family;
  final String packageType;
  final int romKb;
  final int ramBytes;
  final int timers;
  final bool enabled;
  final int phase;

  factory ChipFlagConfig.fromJson(Map<String, dynamic> json) => ChipFlagConfig(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        family: (json['family'] as String?) ?? 'MCS-51',
        packageType: (json['package'] as String?) ?? 'DIP-40',
        romKb: (json['romKb'] as num?)?.toInt() ?? 0,
        ramBytes: (json['ramBytes'] as num?)?.toInt() ?? 0,
        timers: (json['timers'] as num?)?.toInt() ?? 0,
        enabled: (json['enabled'] as bool?) ?? false,
        phase: (json['phase'] as num?)?.toInt() ?? 1,
      );

  @override
  List<Object?> get props =>
      [id, name, family, packageType, romKb, ramBytes, timers, enabled, phase];
}

class CategoryFlagConfig extends Equatable {
  const CategoryFlagConfig({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.colorHex,
    required this.order,
    required this.enabled,
  });

  final String id;
  final String name;
  final String description;
  final String icon;
  final String colorHex;
  final int order;
  final bool enabled;

  factory CategoryFlagConfig.fromJson(Map<String, dynamic> json) =>
      CategoryFlagConfig(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        description: (json['description'] as String?) ?? '',
        icon: (json['icon'] as String?) ?? 'category',
        colorHex: (json['colorHex'] as String?) ?? '#0F766E',
        order: (json['order'] as num?)?.toInt() ?? 0,
        enabled: (json['enabled'] as bool?) ?? true,
      );

  @override
  List<Object?> get props =>
      [id, name, description, icon, colorHex, order, enabled];
}

class SubFeatureFlag extends Equatable {
  const SubFeatureFlag({
    required this.id,
    required this.name,
    required this.enabled,
  });

  final String id;
  final String name;
  final bool enabled;

  factory SubFeatureFlag.fromJson(Map<String, dynamic> json) => SubFeatureFlag(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        enabled: (json['enabled'] as bool?) ?? true,
      );

  @override
  List<Object?> get props => [id, name, enabled];
}

class ToolFeatureFlag extends Equatable {
  const ToolFeatureFlag({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.icon,
    required this.colorHex,
    required this.order,
    required this.enabled,
    required this.subFeatures,
  });

  final String id;
  final String name;
  final String description;
  final String category;
  final String icon;
  final String colorHex;
  final int order;
  final bool enabled;
  final Map<String, SubFeatureFlag> subFeatures;

  factory ToolFeatureFlag.fromJson(Map<String, dynamic> json) {
    final rawSub = (json['features'] as Map<String, dynamic>?) ?? const {};
    final subs = <String, SubFeatureFlag>{};
    for (final entry in rawSub.entries) {
      if (entry.value is Map<String, dynamic>) {
        subs[entry.key] =
            SubFeatureFlag.fromJson(entry.value as Map<String, dynamic>);
      }
    }
    return ToolFeatureFlag(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      icon: (json['icon'] as String?) ?? 'widgets',
      colorHex: (json['colorHex'] as String?) ?? '#0F766E',
      order: (json['order'] as num?)?.toInt() ?? 0,
      enabled: (json['enabled'] as bool?) ?? true,
      subFeatures: subs,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        category,
        icon,
        colorHex,
        order,
        enabled,
        subFeatures,
      ];
}

enum AdPlacementType { banner, interstitial, appOpen, native, rewarded }

class AdPlacementRule extends Equatable {
  const AdPlacementRule({
    required this.id,
    required this.testId,
    required this.type,
    required this.page,
    required this.cooldownSeconds,
    required this.enabled,
  });

  final String id;
  final String? testId;
  final AdPlacementType type;
  final String page;
  final int cooldownSeconds;
  final bool enabled;

  static AdPlacementType _parseType(String raw) {
    switch (raw.toLowerCase()) {
      case 'interstitial':
        return AdPlacementType.interstitial;
      case 'app_open':
        return AdPlacementType.appOpen;
      case 'native':
        return AdPlacementType.native;
      case 'rewarded':
        return AdPlacementType.rewarded;
      default:
        return AdPlacementType.banner;
    }
  }

  factory AdPlacementRule.fromJson(Map<String, dynamic> json) =>
      AdPlacementRule(
        id: (json['id'] as String?) ?? '',
        testId: json['testId'] as String?,
        type: _parseType((json['type'] as String?) ?? 'banner'),
        page: (json['page'] as String?) ?? '_all',
        cooldownSeconds: (json['cooldownSeconds'] as num?)?.toInt() ?? 0,
        enabled: (json['enabled'] as bool?) ?? false,
      );

  @override
  List<Object?> get props => [id, testId, type, page, cooldownSeconds, enabled];
}

class AdMobFeatureConfig extends Equatable {
  const AdMobFeatureConfig({required this.enabled, required this.ads});

  final bool enabled;
  final List<AdPlacementRule> ads;

  factory AdMobFeatureConfig.fromJson(Map<String, dynamic> json) =>
      AdMobFeatureConfig(
        enabled: (json['enabled'] as bool?) ?? false,
        ads: (json['ads'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(AdPlacementRule.fromJson)
            .toList(),
      );

  @override
  List<Object?> get props => [enabled, ads];
}

class FeatureFlagConfig extends Equatable {
  const FeatureFlagConfig({
    required this.version,
    required this.app,
    required this.shell,
    required this.layout,
    required this.chips,
    required this.categories,
    required this.features,
    required this.admob,
  });

  final String version;
  final AppMetaConfig app;
  final ShellConfig shell;
  final LayoutFlagConfig layout;
  final List<ChipFlagConfig> chips;
  final List<CategoryFlagConfig> categories;
  final List<ToolFeatureFlag> features;
  final AdMobFeatureConfig admob;

  factory FeatureFlagConfig.fromJson(Map<String, dynamic> json) {
    final cats = (json['categories'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CategoryFlagConfig.fromJson)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    final feats = (json['features'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ToolFeatureFlag.fromJson)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    final chips = (json['chips'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(ChipFlagConfig.fromJson)
        .toList();
    return FeatureFlagConfig(
      version: (json['version'] as String?) ?? '2.0.0',
      app: AppMetaConfig.fromJson(
          (json['app'] as Map<String, dynamic>?) ?? const {}),
      shell: ShellConfig.fromJson(
          (json['shell'] as Map<String, dynamic>?) ?? const {}),
      layout: LayoutFlagConfig.fromJson(
          (json['layout'] as Map<String, dynamic>?) ?? const {}),
      chips: chips,
      categories: cats,
      features: feats,
      admob: AdMobFeatureConfig.fromJson(
          (json['admob'] as Map<String, dynamic>?) ?? const {}),
    );
  }

  static Map<String, dynamic> deepMergeConfigMaps(
    Map<String, dynamic> base,
    Map<String, dynamic> overlay,
  ) {
    final out = Map<String, dynamic>.from(base);
    for (final entry in overlay.entries) {
      final key = entry.key;
      final val = entry.value;
      final existing = out[key];
      if (existing is Map<String, dynamic> && val is Map<String, dynamic>) {
        out[key] = deepMergeConfigMaps(existing, val);
      } else if (existing is List && val is List && _isKeyedArray(key)) {
        out[key] = _mergeKeyedLists(key, existing, val);
      } else {
        out[key] = val;
      }
    }
    return out;
  }

  static bool _isKeyedArray(String key) =>
      key == 'categories' ||
      key == 'chips' ||
      key == 'features' ||
      key == 'destinations' ||
      key == 'ads';

  static String _listKey(String arrayKey, Map<String, dynamic> item) {
    if (arrayKey == 'ads') {
      return '${item['type'] ?? 'banner'}::${item['page'] ?? '_all'}';
    }
    return (item['id'] ?? '').toString();
  }

  static List<dynamic> _mergeKeyedLists(
    String arrayKey,
    List<dynamic> base,
    List<dynamic> overlay,
  ) {
    final orderedKeys = <String>[];
    final map = <String, Map<String, dynamic>>{};
    for (final item in base.whereType<Map<String, dynamic>>()) {
      final k = _listKey(arrayKey, item);
      if (k.isEmpty) continue;
      if (!map.containsKey(k)) orderedKeys.add(k);
      map[k] = Map<String, dynamic>.from(item);
    }
    for (final item in overlay.whereType<Map<String, dynamic>>()) {
      final k = _listKey(arrayKey, item);
      if (k.isEmpty) continue;
      if (map.containsKey(k)) {
        map[k] = deepMergeConfigMaps(map[k]!, item);
      } else {
        orderedKeys.add(k);
        map[k] = Map<String, dynamic>.from(item);
      }
    }
    return orderedKeys.map((k) => map[k]!).toList();
  }

  static FeatureFlagConfig mergeJsonLayers(String baseRaw, String envRaw) {
    final baseMap = jsonDecode(baseRaw) as Map<String, dynamic>;
    final envMap = jsonDecode(envRaw) as Map<String, dynamic>;
    return FeatureFlagConfig.fromJson(deepMergeConfigMaps(baseMap, envMap));
  }

  static FeatureFlagConfig? tryParse(String raw) {
    try {
      return FeatureFlagConfig.fromJson(
          jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  List<Object?> get props =>
      [version, app, shell, layout, chips, categories, features, admob];
}
