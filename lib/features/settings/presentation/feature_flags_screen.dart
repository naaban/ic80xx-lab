import 'package:flutter/material.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/primitives.dart';

class FeatureFlagsScreen extends StatelessWidget {
  const FeatureFlagsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final flags = FeatureFlagService.instance;
    final brand = context.brand;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Feature Flags & Config'),
        actions: [
          TextButton(
            onPressed: flags.resetOverrides,
            child: const Text('Reset'),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: flags,
        builder: (context, _) {
          if (!flags.isInitialized) {
            return const AppEmptyState(
              icon: Icons.tune,
              title: 'Config Not Initialized',
              message: 'Startup config has not been loaded yet.',
            );
          }
          final cfg = flags.config;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.space3),
            children: [
              LabCard(
                tintColor: brand.primary,
                child: Text(
                  'Env: ${flags.activeEnvironment}  ·  Config v${cfg.version}  ·  App ID: ${cfg.app.androidAppId}',
                  style: AppTypography.mono.copyWith(fontSize: 11.5),
                ),
              ),
              const SizedBox(height: 12),
              const SectionHeader(title: 'Chip Family Flags'),
              ...cfg.chips.map(
                (c) => SwitchListTile(
                  title: Text('${c.name} (${c.packageType})'),
                  subtitle: Text('${c.family} · Phase ${c.phase}'),
                  value: flags.isChipEnabled(c.id),
                  onChanged: (v) => flags.setEnabled('chip:${c.id}', v),
                ),
              ),
              const SizedBox(height: 8),
              const SectionHeader(title: 'Features & Sub-Features'),
              ...cfg.features.map(
                (f) => Column(
                  children: [
                    SwitchListTile(
                      title: Text(f.name),
                      subtitle: Text('${f.id} (${f.category})'),
                      value: flags.isEnabled(f.id),
                      onChanged: (v) => flags.setEnabled(f.id, v),
                    ),
                    ...f.subFeatures.values.map(
                      (sub) => Padding(
                        padding: const EdgeInsets.only(left: 24),
                        child: SwitchListTile(
                          dense: true,
                          title: Text(sub.name),
                          subtitle: Text(sub.id, style: AppTypography.mono.copyWith(fontSize: 11)),
                          value: flags.isEnabled(sub.id),
                          onChanged: (v) => flags.setEnabled(sub.id, v),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
