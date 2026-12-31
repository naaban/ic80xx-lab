import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/models/ic80xx_models.dart';
import 'simulator_providers.dart';

class SavedExperimentsScreen extends ConsumerWidget {
  const SavedExperimentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    final items = ref.watch(savedExperimentsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Saved Experiments')),
      body: items.isEmpty
          ? const AppEmptyState(
              icon: Icons.bookmark_border_rounded,
              title: 'No Saved Snapshots Yet',
              message:
                  'Open ASM Step Debugger and tap the bookmark icon to save a program snapshot locally.',
            )
          : ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.space3),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final e = items[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: LabCard(
                    onTap: () {
                      final ctrl = ref.read(asmLabProvider.notifier);
                      ctrl.setVariant(Mcs51Variant.fromId(e.variantId));
                      ctrl.setCrystal(e.crystalHz);
                      ctrl.assembleAndLoad(e.asmSource);
                      context.push(FeatureFlagService.instance
                          .resolveRoute('asm_debugger'));
                    },
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.name, style: AppTypography.titleMd),
                              const SizedBox(height: 2),
                              Text(
                                e.notes,
                                style: AppTypography.bodySm
                                    .copyWith(color: brand.textMuted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Delete snapshot',
                          onPressed: () => ref
                              .read(savedExperimentsProvider.notifier)
                              .remove(e.id),
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
