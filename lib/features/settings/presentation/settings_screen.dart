import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../core/storage/app_settings_provider.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../../ui_kit/widgets/primitives.dart';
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
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: [
          const SectionHeader(title: 'Appearance'),
          LabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Theme Mode', style: AppTypography.titleMd),
                const SizedBox(height: 8),
                OptionChipGroup<ThemeMode>(
                  options: ThemeMode.values,
                  selected: settings.themeMode,
                  labelBuilder: (m) =>
                      m.name[0].toUpperCase() + m.name.substring(1),
                  onSelected: (m) =>
                      ref.read(appSettingsProvider.notifier).setThemeMode(m),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const SectionHeader(title: 'Lab Defaults'),
          LabCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Default Crystal Oscillator',
                    style: AppTypography.titleMd),
                const SizedBox(height: 8),
                CrystalFrequencyPicker(
                  selectedHz: settings.defaultCrystalHz,
                  onChanged: (hz) {
                    ref
                        .read(appSettingsProvider.notifier)
                        .setDefaultCrystal(hz);
                    ref.read(asmLabProvider.notifier).setCrystal(hz);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const SectionHeader(title: 'Configuration & Data'),
          FeatureActionTile(
            item: FeatureTileItem(
              id: 'feature_flags',
              title: 'Feature Flags & Config',
              description: 'Inspect chips, env layer & toggle sub-features',
              icon: Icons.tune_rounded,
              color: AppColors.info,
              onTap: () => context.push(flags.resolveRoute('feature_flags')),
            ),
          ),
          const SizedBox(height: 8),
          FeatureActionTile(
            item: FeatureTileItem(
              id: 'about',
              title: 'About & Safety Disclaimer',
              description: 'Version 2.0.0 · com.nortons.a8051microcontroller',
              icon: Icons.info_outline_rounded,
              color: AppColors.primary,
              onTap: () => context.push(flags.resolveRoute('about')),
            ),
          ),
          const SizedBox(height: 8),
          FeatureActionTile(
            tintCard: true,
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
                      content: Text(
                          'Cleared quiz progress, snapshots & flag overrides'),
                    ),
                  );
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
