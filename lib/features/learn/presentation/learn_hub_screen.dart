import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/icon_registry.dart';
import '../../../ui_kit/widgets/lab_components.dart';

class LearnHubScreen extends StatelessWidget {
  const LearnHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final flags = FeatureFlagService.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Learn')),
      body: ListenableBuilder(
        listenable: flags,
        builder: (context, _) {
          final items = flags.featuresForCategory('learn');

          return ListView(
            children: [
              InstrumentSection(
                title: 'MCS-51 / 8051 Reference',
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                showBottomDivider: false,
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
            ],
          );
        },
      ),
    );
  }
}
