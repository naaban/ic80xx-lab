import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:ic80xx_lab/core/feature_flags/feature_flag_service.dart';
import 'package:ic80xx_lab/core/feature_flags/feature_flags.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late String baseJson;
  late String devJson;
  late String prodJson;
  late String routerJson;

  setUpAll(() {
    baseJson = File('assets/config/all.json').readAsStringSync();
    devJson = File('assets/config/development.json').readAsStringSync();
    prodJson = File('assets/config/production.json').readAsStringSync();
    routerJson = File('assets/config/router.json').readAsStringSync();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FeatureFlagService.instance.loadFromJsonStrings(
      baseJson: baseJson,
      envJson: devJson,
      routerJson: routerJson,
      environment: 'development',
    );
    await FeatureFlagService.instance.resetOverrides();
  });

  test('3-layer merge preserves base schema and applies dev subtitle overlay', () {
    final cfg = FeatureFlagConfig.mergeJsonLayers(baseJson, devJson);
    expect(cfg.app.name, '80xx IC Lab');
    expect(cfg.app.subtitle, contains('(Dev)'));
    expect(cfg.app.androidAppId, 'com.nortons.a8051microcontroller');
    expect(cfg.admob.enabled, isFalse);
  });

  test('production overlay keeps exact Play package name and ads disabled', () {
    final cfg = FeatureFlagConfig.mergeJsonLayers(baseJson, prodJson);
    expect(cfg.app.androidAppId, 'com.nortons.a8051microcontroller');
    expect(cfg.admob.enabled, isFalse);
  });

  test('MCS-51, 8085A, 8255A & 8253 chips are enabled while 8086 remains gated off', () {
    final flags = FeatureFlagService.instance;
    expect(flags.isChipEnabled('8051'), isTrue);
    expect(flags.isChipEnabled('8052'), isTrue);
    expect(flags.isChipEnabled('at89s51'), isTrue);
    expect(flags.isChipEnabled('8031'), isTrue);
    expect(flags.isChipEnabled('8085a'), isTrue);
    expect(flags.isChipEnabled('8255a'), isTrue);
    expect(flags.isChipEnabled('8253'), isTrue);
    expect(flags.isChipEnabled('8086'), isFalse);
  });

  test('colon-qualified sub-feature inherits parent and category disable state', () async {
    final flags = FeatureFlagService.instance;
    expect(flags.isEnabled('asm_debugger:virtualBench'), isTrue);

    await flags.setEnabled('asm_debugger', false);
    expect(flags.isEnabled('asm_debugger:virtualBench'), isFalse);

    await flags.resetOverrides();
    await flags.setEnabled('simulator', false);
    expect(flags.isEnabled('uart_lab:baudErrorMatrix'), isFalse);
  });

  test('router resolves direct and colon-qualified feature IDs', () {
    final flags = FeatureFlagService.instance;
    expect(flags.resolveRoute('pinout_explorer'), '/learn/pinout');
    expect(flags.resolveRoute('asm_debugger:virtualBench'), '/lab/asm');
    expect(flags.resolveRoute('uart_lab'), '/lab/uart');
    expect(flags.resolveRoute('bus_timing'), '/lab/bus-timing');
    expect(flags.resolveRoute('i8085_lab'), '/lab/8085');
    expect(flags.resolveRoute('i8085_lab:interrupts'), '/lab/8085');
    expect(flags.resolveRoute('i8255_lab'), '/lab/8255');
    expect(flags.resolveRoute('i8253_lab'), '/lab/8253');
  });
}
