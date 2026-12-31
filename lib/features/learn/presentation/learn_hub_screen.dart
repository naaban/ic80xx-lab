import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/icon_registry.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../../ui_kit/widgets/primitives.dart';

class LearnHubScreen extends StatelessWidget {
  const LearnHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final flags = FeatureFlagService.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Learn 8051 & 80XX')),
      body: ListenableBuilder(
        listenable: flags,
        builder: (context, _) {
          final items = flags.featuresForCategory('learn');
          final phase2 = flags.isInitialized
              ? flags.config.chips.where((c) => !c.enabled).toList()
              : const [];

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.space3),
            children: [
              ...items.map(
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
              if (phase2.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.space4),
                const SectionHeader(title: 'Upcoming 80XX Family (Phase 2/3)'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: phase2
                      .map(
                        (c) => SignalBadge(
                          label: '${c.name} · Phase ${c.phase}',
                          color: brand.textMuted,
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
