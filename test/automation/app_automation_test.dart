import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ic80xx_lab/app/app.dart';
import 'package:ic80xx_lab/app/router.dart';
import 'package:ic80xx_lab/core/feature_flags/feature_flag_service.dart';
import 'package:ic80xx_lab/core/storage/app_settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    final baseJson = File('assets/config/all.json').readAsStringSync();
    final devJson = File('assets/config/development.json').readAsStringSync();
    final routerJson = File('assets/config/router.json').readAsStringSync();
    FeatureFlagService.instance.loadFromJsonStrings(
      baseJson: baseJson,
      envJson: devJson,
      routerJson: routerJson,
    );
  });

  Future<void> pumpRoute(WidgetTester tester, String path) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: Ic80xxLabApp(router: AppRouter.createRouter(initialLocation: path)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Home renders cleanly at 360px and switches shell tabs',
      (tester) async {
    await pumpRoute(tester, '/');
    expect(tester.takeException(), isNull);
    expect(find.text('80xx IC Lab'), findsOneWidget);

    await tester.tap(find.text('Learn'));
    await tester.pumpAndSettle();
    expect(find.text('DIP-40 Pinout'), findsOneWidget);

    await tester.tap(find.text('Lab'));
    await tester.pumpAndSettle();
    expect(find.text('ASM Step Debugger'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Feature Flags & Config'), findsOneWidget);
  });

  testWidgets('Key simulation and learning routes mount with zero overflow',
      (tester) async {
    for (final path in [
      '/learn/pinout',
      '/learn/internals',
      '/learn/instructions',
      '/learn/modes',
      '/learn/quiz',
      '/lab/asm',
      '/lab/timer',
      '/lab/uart',
      '/lab/interrupts',
      '/lab/bus-timing',
      '/lab/8085',
      '/lab/8255',
      '/lab/8253',
      '/lab/scenarios',
      '/lab/saved',
      '/calculators',
      '/settings/feature-flags',
      '/settings/about',
    ]) {
      await pumpRoute(tester, path);
      expect(tester.takeException(), isNull, reason: 'Failed on route $path');
    }
  });
}
