import 'package:flutter/material.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/ic80xx_learn_data.dart';

class InternalDiagramScreen extends StatefulWidget {
  const InternalDiagramScreen({super.key});

  @override
  State<InternalDiagramScreen> createState() => _InternalDiagramScreenState();
}

class _InternalDiagramScreenState extends State<InternalDiagramScreen> {
  String _selectedId = Ic80xxLearnData.archBlocks.first.id;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final active =
        Ic80xxLearnData.archBlocks.firstWhere((b) => b.id == _selectedId);

    return Scaffold(
      appBar: AppBar(title: const Text('Internal Architecture')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: [
          LabCard(
            tintColor: brand.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(active.title, style: AppTypography.titleLg),
                const SizedBox(height: 2),
                Text(
                  active.subtitle,
                  style: AppTypography.mono.copyWith(color: brand.primary),
                ),
                const SizedBox(height: 8),
                Text(active.details, style: AppTypography.bodyMd),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: Ic80xxLearnData.archBlocks.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.5,
            ),
            itemBuilder: (context, i) {
              final b = Ic80xxLearnData.archBlocks[i];
              final sel = b.id == _selectedId;
              return LabCard(
                tintColor: sel ? brand.primary : null,
                onTap: () => setState(() => _selectedId = b.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      b.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.titleMd.copyWith(fontSize: 13.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      b.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm
                          .copyWith(fontSize: 11.5, color: brand.textMuted),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
