import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../core/storage/app_settings_provider.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/tokens/icon_registry.dart';
import '../../../ui_kit/widgets/lab_components.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../../learn/domain/ic80xx_learn_data.dart';
import '../../simulator/domain/data/ic80xx_scenarios.dart';
import '../../simulator/domain/models/ic80xx_models.dart';
import '../../simulator/presentation/simulator_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const _quickFeatureIds = [
    'asm_debugger',
    'timer_lab',
    'uart_lab',
    'bus_timing',
    'pinout_explorer',
    'calculators',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = context.brand;
    final flags = FeatureFlagService.instance;
    final settings = ref.watch(appSettingsProvider);
    final quiz = ref.watch(quizProgressProvider);
    final saved = ref.watch(savedExperimentsProvider);
    final variant = Mcs51Variant.fromId(settings.defaultChipId);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              flags.isInitialized ? flags.config.app.name : 'IC80XX-Lab',
              style: AppTypography.titleLg,
            ),
            Text(
              flags.isInitialized
                  ? flags.config.app.subtitle
                  : '8051 & 80XX Microcontroller Lab',
              style: AppTypography.bodySm.copyWith(color: brand.textMuted),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Engineering Calculators',
            onPressed: () => context.push(flags.resolveRoute('calculators')),
            icon: const Icon(Icons.calculate_outlined),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: flags,
        builder: (context, _) {
          final layout = flags.isInitialized ? flags.config.layout : null;
          final activeChips = flags.enabledChips;
          final wide = MediaQuery.sizeOf(context).width >= 760;
          final quickCols = wide
              ? (layout?.homeModeColumnsMd ?? 4)
              : (layout?.homeModeColumnsXs ?? 2);

          // Driven directly from assets/config/all.json — no duplicated metadata.
          final quickItems = flags.isInitialized
              ? _quickFeatureIds
                  .where(flags.isEnabled)
                  .map((id) {
                    final f = flags.config.features
                        .where((item) => item.id == id)
                        .firstOrNull;
                    if (f == null) return null;
                    return FeatureTileItem(
                      id: f.id,
                      title: f.name,
                      description: f.description,
                      icon: IconRegistry.resolve(f.icon),
                      color: AppColors.fromHex(f.colorHex),
                      onTap: () => context.push(flags.resolveRoute(f.id)),
                    );
                  })
                  .whereType<FeatureTileItem>()
                  .toList()
              : const <FeatureTileItem>[];

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.space3),
            children: [
              if (layout?.showHeroChip ?? true) ...[
                LabCard(
                  tintColor: brand.primary,
                  padding: const EdgeInsets.all(AppSpacing.space4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.memory_rounded,
                              color: brand.primary, size: 28),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(variant.label,
                                    style: AppTypography.titleLg),
                                Text(
                                  '${variant.internalRomKb} KB ROM · ${variant.internalRamBytes} B RAM · ${variant.timerCount} Timers · ${CrystalFrequencyPicker.formatMhz(settings.defaultCrystalHz)}',
                                  style: AppTypography.mono.copyWith(
                                    fontSize: 11.5,
                                    color: brand.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      OptionChipGroup<String>(
                        options: activeChips.map((c) => c.id).toList(),
                        selected: settings.defaultChipId,
                        labelBuilder: (id) =>
                            activeChips.firstWhere((c) => c.id == id).name,
                        onSelected: (id) {
                          ref
                              .read(appSettingsProvider.notifier)
                              .setDefaultChip(id);
                          ref
                              .read(asmLabProvider.notifier)
                              .setVariant(Mcs51Variant.fromId(id));
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.space3),
              ],
              if (layout?.showProgressCard ?? true) ...[
                Row(
                  children: [
                    Expanded(
                      child: MetricTile(
                        label: 'Quiz Mastery',
                        value:
                            '${quiz.values.where((v) => v).length}/${Ic80xxLearnData.quizQuestions.length}',
                        subtitle: 'Tap to continue',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MetricTile(
                        label: 'Saved Labs',
                        value: '${saved.length}',
                        accent: AppColors.secondary,
                        subtitle: 'Local snapshots',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MetricTile(
                        label: '1 MC (µs)',
                        value: (12.0 / settings.defaultCrystalHz * 1e6)
                            .toStringAsFixed(3),
                        accent: AppColors.info,
                        subtitle: 'f_osc ÷ 12',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.space4),
              ],
              if (quickItems.isNotEmpty) ...[
                const SectionHeader(title: 'Quick Launch'),
                DynamicFeatureGrid(
                  items: quickItems,
                  columns: quickCols,
                  childAspectRatio: wide ? 1.5 : 1.38,
                ),
              ],
              if (layout?.showFeaturedScenarios ?? true) ...[
                const SizedBox(height: AppSpacing.space4),
                SectionHeader(
                  title: 'Featured Fault & Lab Demos',
                  trailing: TextButton(
                    onPressed: () =>
                        context.push(flags.resolveRoute('scenarios')),
                    child: const Text('See all'),
                  ),
                ),
                ...Ic80xxScenarios.all.take(3).map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: FeatureActionTile(
                          tintCard: s.isFaultDemo,
                          item: FeatureTileItem(
                            id: s.id,
                            title: s.title,
                            description: s.description,
                            icon: s.isFaultDemo
                                ? Icons.warning_amber_rounded
                                : Icons.science_outlined,
                            color: s.isFaultDemo
                                ? AppColors.danger
                                : AppColors.success,
                            badgeLabel: s.isFaultDemo ? 'FAULT' : 'DEMO',
                            onTap: () {
                              ref.read(asmLabProvider.notifier).loadScenario(s);
                              context.push(flags.resolveRoute('asm_debugger'));
                            },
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
