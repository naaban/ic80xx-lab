import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'feature_flags.dart';

class RouterConfigRegistry extends Equatable {
  const RouterConfigRegistry({
    required this.version,
    required this.routes,
  });

  final String version;
  final Map<String, String> routes;

  static const Map<String, String> defaultRoutes = {
    'home': '/',
    'learn': '/learn',
    'pinout_explorer': '/learn/pinout',
    'internal_diagram': '/learn/internals',
    'instruction_ref': '/learn/instructions',
    'modes_guide': '/learn/modes',
    'quiz_hub': '/learn/quiz',
    'lab': '/lab',
    'asm_debugger': '/lab/asm',
    'timer_lab': '/lab/timer',
    'uart_lab': '/lab/uart',
    'interrupt_lab': '/lab/interrupts',
    'bus_timing': '/lab/bus-timing',
    'i8085_lab': '/lab/8085',
    'i8255_lab': '/lab/8255',
    'i8253_lab': '/lab/8253',
    'scenarios': '/lab/scenarios',
    'saved_experiments': '/lab/saved',
    'calculators': '/calculators',
    'calculator_detail': '/calculators/:calcId',
    'settings': '/settings',
    'feature_flags': '/settings/feature-flags',
    'about': '/settings/about',
  };

  factory RouterConfigRegistry.defaults() => const RouterConfigRegistry(
        version: '1.0.0',
        routes: defaultRoutes,
      );

  factory RouterConfigRegistry.fromJson(Map<String, dynamic> json) {
    final rawRoutes = (json['routes'] as Map<String, dynamic>?) ?? const {};
    final merged = Map<String, String>.from(defaultRoutes);
    for (final entry in rawRoutes.entries) {
      if (entry.value is String && (entry.value as String).isNotEmpty) {
        merged[entry.key] = entry.value as String;
      }
    }
    return RouterConfigRegistry(
      version: (json['version'] as String?) ?? '1.0.0',
      routes: merged,
    );
  }

  static RouterConfigRegistry? tryParse(String raw) {
    try {
      return RouterConfigRegistry.fromJson(
          jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  String pathFor(String id) {
    final direct = routes[id];
    if (direct != null) return direct;
    final parsed = FeatureId.parse(id);
    if (parsed.isSubFeature) {
      return routes[parsed.feature] ?? '/';
    }
    return '/';
  }

  @override
  List<Object?> get props => [version, routes];
}

class AppConfigBundle extends Equatable {
  const AppConfigBundle({
    required this.config,
    required this.router,
  });

  final FeatureFlagConfig config;
  final RouterConfigRegistry router;

  factory AppConfigBundle.fromJsonStrings({
    required String baseJson,
    required String envJson,
    required String routerJson,
  }) =>
      AppConfigBundle(
        config: FeatureFlagConfig.mergeJsonLayers(baseJson, envJson),
        router: RouterConfigRegistry.tryParse(routerJson) ??
            RouterConfigRegistry.defaults(),
      );

  @override
  List<Object?> get props => [config, router];
}
