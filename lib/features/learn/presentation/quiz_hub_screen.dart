import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/feature_flags/feature_flag_service.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../../simulator/presentation/simulator_providers.dart';
import '../domain/ic80xx_learn_data.dart';

class QuizHubScreen extends ConsumerStatefulWidget {
  const QuizHubScreen({super.key});

  @override
  ConsumerState<QuizHubScreen> createState() => _QuizHubScreenState();
}

class _QuizHubScreenState extends ConsumerState<QuizHubScreen> {
  final Map<String, int> _selected = {};

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final progress = ref.watch(quizProgressProvider);
    final showExp =
        FeatureFlagService.instance.isEnabled('quiz_hub:explanations');
    final correctCount = progress.values.where((v) => v).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Scenario Quiz')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: [
          MetricTile(
            label: 'Mastery Score',
            value: '$correctCount / ${Ic80xxLearnData.quizQuestions.length}',
            subtitle: 'Senior-EE debugging & datasheet checks',
          ),
          const SizedBox(height: 12),
          ...Ic80xxLearnData.quizQuestions.map((q) {
            final chosen = _selected[q.id];
            final answered = chosen != null;
            final isRight = chosen == q.correctIndex;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LabCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(q.prompt, style: AppTypography.titleMd),
                    const SizedBox(height: 8),
                    ...List.generate(q.options.length, (idx) {
                      final isChosen = chosen == idx;
                      final showCorrect = answered && idx == q.correctIndex;
                      final color = showCorrect
                          ? AppColors.success
                          : (isChosen && !isRight
                              ? AppColors.danger
                              : brand.border);
                      final adapted =
                          AppColors.adaptForDark(color, isDark: brand.isDark);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: InkWell(
                          borderRadius: AppRadius.brSm,
                          onTap: () {
                            setState(() => _selected[q.id] = idx);
                            ref
                                .read(quizProgressProvider.notifier)
                                .record(q.id, idx == q.correctIndex);
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              color: isChosen || showCorrect
                                  ? adapted.withValues(alpha: 0.14)
                                  : brand.surfaceCard,
                              borderRadius: AppRadius.brSm,
                              border: Border.all(
                                color: isChosen || showCorrect
                                    ? adapted
                                    : brand.border,
                              ),
                            ),
                            child: Text(q.options[idx],
                                style: AppTypography.bodySm),
                          ),
                        ),
                      );
                    }),
                    if (answered && showExp) ...[
                      const SizedBox(height: 6),
                      Text(
                        q.explanation,
                        style: AppTypography.bodySm.copyWith(
                          color: isRight
                              ? brand.signalHigh
                              : brand.signalFault,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
