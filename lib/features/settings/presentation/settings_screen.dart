import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../core/storage/app_settings_provider.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../simulator/presentation/simulator_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    final flags = FeatureFlagService.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          InstrumentSection(
            title: 'Appearance',
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (sel) => ref
                  .read(appSettingsProvider.notifier)
                  .setThemeMode(sel.first),
            ),
          ),
          InstrumentSection(
            title: 'Bench Defaults',
            child: InstrumentDropdown<double>(
              label: 'Default Crystal (XTAL)',
              value: CrystalFrequencyPicker.defaultPresetsHz.contains(settings.defaultCrystalHz)
                  ? settings.defaultCrystalHz
                  : 11059200,
              items: CrystalFrequencyPicker.defaultPresetsHz,
              labelBuilder: CrystalFrequencyPicker.formatMhz,
              onChanged: (hz) {
                ref.read(appSettingsProvider.notifier).setDefaultCrystal(hz);
                ref.read(asmLabProvider.notifier).setCrystal(hz);
              },
            ),
          ),
          InstrumentSection(
            title: 'System & Config',
            showBottomDivider: false,
            child: Column(
              children: [
                FeatureActionTile(
                  item: FeatureTileItem(
                    id: 'feature_flags',
                    title: 'Feature Flags & Config',
                    description: 'Toggle chips, modules & inspect active env',
                    icon: Icons.tune_rounded,
                    color: AppColors.info,
                    onTap: () => context.push(flags.resolveRoute('feature_flags')),
                  ),
                ),
                FeatureActionTile(
                  item: FeatureTileItem(
                    id: 'about',
                    title: 'About & Disclaimer',
                    description: 'v2.0.0+10001 · com.nortons.a8051microcontroller',
                    icon: Icons.info_outline_rounded,
                    color: AppColors.primary,
                    onTap: () => context.push(flags.resolveRoute('about')),
                  ),
                ),
                FeatureActionTile(
                  item: FeatureTileItem(
                    id: 'reset_data',
                    title: 'Reset Local Lab Data',
                    description: 'Clears quiz mastery, snapshots & flag overrides',
                    icon: Icons.delete_sweep_outlined,
                    color: AppColors.danger,
                    onTap: () async {
                      await ref.read(quizProgressProvider.notifier).clear();
                      await ref.read(savedExperimentsProvider.notifier).clearAll();
                      await flags.resetOverrides();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Cleared quiz progress, snapshots & flag overrides'),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
