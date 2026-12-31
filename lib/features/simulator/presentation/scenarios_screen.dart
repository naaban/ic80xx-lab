import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/data/ic80xx_scenarios.dart';
import 'simulator_providers.dart';

class ScenariosScreen extends ConsumerWidget {
  const ScenariosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    return Scaffold(
      appBar: AppBar(title: const Text('Scenarios & Fault Demos')),
      body: ListView.builder(
        padding: const EdgeInsets.all(AppSpacing.space3),
        itemCount: Ic80xxScenarios.all.length,
        itemBuilder: (context, i) {
          final s = Ic80xxScenarios.all[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: LabCard(
              tintColor: s.isFaultDemo ? AppColors.danger : null,
              onTap: () {
                ref.read(asmLabProvider.notifier).loadScenario(s);
                context.push(
                    FeatureFlagService.instance.resolveRoute('asm_debugger'));
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(s.title, style: AppTypography.titleMd),
                      ),
                      SignalBadge(
                        label: s.isFaultDemo ? 'FAULT' : s.variant.id.toUpperCase(),
                        color: s.isFaultDemo
                            ? AppColors.danger
                            : AppColors.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(s.description, style: AppTypography.bodySm),
                  const SizedBox(height: 6),
                  Text(
                    s.learningNote,
                    style: AppTypography.bodySm.copyWith(
                      fontSize: 11.5,
                      color: brand.textMuted,
                    ),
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
