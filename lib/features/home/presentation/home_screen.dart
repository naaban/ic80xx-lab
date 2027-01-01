import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../core/storage/app_settings_provider.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/icon_registry.dart';
import '../../../ui_kit/widgets/lab_components.dart';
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
        title: Text(
          flags.isInitialized ? flags.config.app.name : '80xx IC Lab',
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
            children: [
              if (layout?.showHeroChip ?? true)
                InstrumentSection(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: InstrumentDropdown<String>(
                              label: 'Target Device',
                              value: activeChips.any((c) => c.id == settings.defaultChipId)
                                  ? settings.defaultChipId
                                  : (activeChips.isNotEmpty ? activeChips.first.id : '8051'),
                              items: activeChips.map((c) => c.id).toList(),
                              labelBuilder: (id) =>
                                  activeChips.firstWhere((c) => c.id == id).name,
                              onChanged: (id) {
                                ref.read(appSettingsProvider.notifier).setDefaultChip(id);
                                ref.read(asmLabProvider.notifier).setVariant(Mcs51Variant.fromId(id));
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: InstrumentDropdown<double>(
                              label: 'Clock (XTAL)',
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
                        ],
                      ),
                      const SizedBox(height: 16),
                      InlineSpecStrip(
                        items: [
                          (label: 'ROM', value: '${variant.internalRomKb} KB', accent: null),
                          (label: 'RAM', value: '${variant.internalRamBytes} B', accent: null),
                          (
                            label: '1 MC',
                            value: '${(12.0 / settings.defaultCrystalHz * 1e6).toStringAsFixed(3)} µs',
                            accent: brand.primary,
                          ),
                          (
                            label: 'Quiz',
                            value: '${quiz.values.where((v) => v).length}/${Ic80xxLearnData.quizQuestions.length}',
                            accent: saved.isNotEmpty ? AppColors.secondary : null,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              if (quickItems.isNotEmpty)
                InstrumentSection(
                  title: 'Workbench',
                  child: DynamicFeatureGrid(
                    items: quickItems,
                    columns: quickCols,
                    childAspectRatio: wide ? 1.9 : 1.75,
                  ),
                ),
              if (layout?.showFeaturedScenarios ?? true)
                InstrumentSection(
                  title: 'Bench Scenarios & Faults',
                  showBottomDivider: false,
                  trailing: TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 28),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => context.push(flags.resolveRoute('scenarios')),
                    child: const Text('All 10 →'),
                  ),
                  child: Column(
                    children: Ic80xxScenarios.all
                        .take(3)
                        .map(
                          (s) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: AccentCallout(
                              title: s.title,
                              message: s.description,
                              color: s.isFaultDemo ? AppColors.danger : brand.primary,
                              onTap: () {
                                ref.read(asmLabProvider.notifier).loadScenario(s);
                                context.push(flags.resolveRoute('asm_debugger'));
                              },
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
