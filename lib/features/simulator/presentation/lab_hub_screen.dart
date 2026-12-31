import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/icon_registry.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../../ui_kit/widgets/primitives.dart';

class LabHubScreen extends StatelessWidget {
  const LabHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final flags = FeatureFlagService.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Simulation Lab')),
      body: ListenableBuilder(
        listenable: flags,
        builder: (context, _) {
          final simTools = flags.featuresForCategory('simulator');
          final calcTools = flags.featuresForCategory('calculators');
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.space3),
            children: [
              const SectionHeader(title: 'Interactive MCS-51 Modes'),
              ...simTools.map(
                (f) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FeatureActionTile(
                    item: FeatureTileItem(
                      id: f.id,
                      title: f.name,
                      description: f.description,
                      icon: IconRegistry.resolve(f.icon),
                      color: AppColors.fromHex(f.colorHex),
                      onTap: () => context.push(flags.resolveRoute(f.id)),
                    ),
                  ),
                ),
              ),
              if (calcTools.isNotEmpty) ...[
                const SizedBox(height: 8),
                const SectionHeader(title: 'Hardware Design Tools'),
                ...calcTools.map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FeatureActionTile(
                      tintCard: true,
                      item: FeatureTileItem(
                        id: f.id,
                        title: f.name,
                        description: f.description,
                        icon: IconRegistry.resolve(f.icon),
                        color: AppColors.fromHex(f.colorHex),
                        onTap: () => context.push(flags.resolveRoute(f.id)),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
