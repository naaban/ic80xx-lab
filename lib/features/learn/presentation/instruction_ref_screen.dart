import 'package:flutter/material.dart';
import '../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../ui_kit/tokens/app_colors.dart';
import '../../../ui_kit/tokens/app_tokens.dart';
import '../../../ui_kit/tokens/app_typography.dart';
import '../../../ui_kit/widgets/primitives.dart';
import '../domain/ic80xx_learn_data.dart';

class InstructionRefScreen extends StatefulWidget {
  const InstructionRefScreen({super.key});

  @override
  State<InstructionRefScreen> createState() => _InstructionRefScreenState();
}

class _InstructionRefScreenState extends State<InstructionRefScreen> {
  String _query = '';
  String _group = 'All';

  static const _groups = ['All', 'Data', 'Arithmetic', 'Logical', 'Boolean', 'Branch'];

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final filtered = Ic80xxLearnData.instructions.where((e) {
      if (_group != 'All' && e.group != _group) return false;
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return e.mnemonic.toLowerCase().contains(q) ||
          e.summary.toLowerCase().contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('MCS-51 ISA Reference')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.space3),
        children: [
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Filter mnemonic or description (e.g., MOVX, DJNZ)...',
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _groups
                  .map(
                    (g) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(g),
                        selected: _group == g,
                        onSelected: (_) => setState(() => _group = g),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 10),
          ...filtered.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: LabCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            e.mnemonic,
                            style: AppTypography.mono.copyWith(
                              fontWeight: FontWeight.w700,
                              color: brand.primary,
                            ),
                          ),
                        ),
                        SignalBadge(
                          label: '${e.bytes}B · ${e.cycles}MC',
                          color: AppColors.secondary,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(e.summary, style: AppTypography.bodySm),
                    const SizedBox(height: 4),
                    Text(
                      'Group: ${e.group}   ·   Flags: ${e.flags}',
                      style: AppTypography.label.copyWith(color: brand.textMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
