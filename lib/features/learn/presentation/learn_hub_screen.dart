import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/tokens/icon_registry.dart';
import '../../../ui_kit/widgets/lab_components.dart';

class LearnHubScreen extends StatelessWidget {
  const LearnHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final flags = FeatureFlagService.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Learn')),
      body: ListenableBuilder(
        listenable: flags,
        builder: (context, _) {
          final items = flags.featuresForCategory('learn');
          final phase2 = flags.isInitialized
              ? flags.config.chips.where((c) => !c.enabled).toList()
              : const [];

          return ListView(
            children: [
              InstrumentSection(
                title: 'MCS-51 / 8051 Reference',
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                showBottomDivider: phase2.isNotEmpty,
                child: Column(
                  children: items
                      .map(
                        (f) => FeatureActionTile(
                          item: FeatureTileItem(
                            id: f.id,
                            title: f.name,
                            description: f.description,
                            icon: IconRegistry.resolve(f.icon),
                            color: AppColors.fromHex(f.colorHex),
                            onTap: () => context.push(flags.resolveRoute(f.id)),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              if (phase2.isNotEmpty)
                InstrumentSection(
                  title: 'Roadmap — 80XX Family',
                  showBottomDivider: false,
                  child: Column(
                    children: phase2
                        .map(
                          (c) => Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: brand.border.withValues(alpha: 0.5),
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${c.name}  ·  ${c.packageType}',
                                    style: AppTypography.mono.copyWith(fontSize: 13),
                                  ),
                                ),
                                Text(
                                  'Phase ${c.phase}',
                                  style: AppTypography.label.copyWith(
                                    color: brand.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
