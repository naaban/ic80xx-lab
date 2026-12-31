import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ic80xx_lab/ui_kit/theme/app_theme.dart';
import 'package:ic80xx_lab/ui_kit/tokens/app_colors.dart';
import 'package:ic80xx_lab/ui_kit/widgets/lab_components.dart';
import 'package:ic80xx_lab/ui_kit/widgets/primitives.dart';

void main() {
  test('AppColors.adaptForDark keeps accent luminance >= 0.18 in dark mode', () {
    for (final c in [
      AppColors.primary,
      AppColors.secondary,
      AppColors.danger,
      AppColors.info,
      AppColors.success,
    ]) {
      final adapted = AppColors.adaptForDark(c, isDark: true);
      expect(adapted.computeLuminance(), greaterThanOrEqualTo(0.18));
    }
  });

  testWidgets('RegisterBitStrip renders cleanly at 360px in Light and Dark mode',
      (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    for (final theme in [AppTheme.light(), AppTheme.dark()]) {
      var toggled = -1;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 780),
              textScaler: TextScaler.linear(1.2),
            ),
            child: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(12),
                child: RegisterBitStrip(
                  title: 'PSW (0xD0)',
                  value: 0xD5,
                  changedMask: 0x80,
                  bitLabels: const ['CY', 'AC', 'F0', 'RS1', 'RS0', 'OV', '—', 'P'],
                  onBitToggle: (b) => toggled = b,
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('CY'));
      await tester.pump();
      expect(toggled, 7);
    }
  });

  testWidgets('OptionChipGroup and CrystalFrequencyPicker select dynamically',
      (tester) async {
    double selectedHz = 11059200;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => CrystalFrequencyPicker(
              selectedHz: selectedHz,
              onChanged: (hz) => setState(() => selectedHz = hz),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('12 MHz'));
    await tester.pump();
    expect(selectedHz, 12000000);
  });
}
