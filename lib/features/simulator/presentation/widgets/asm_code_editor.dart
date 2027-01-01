import 'package:flutter/material.dart';
import '../../../../ui_kit/theme/brand_theme_extension.dart';
import '../../../../ui_kit/tokens/app_colors.dart';
import '../../../../ui_kit/tokens/app_tokens.dart';
import '../../../../ui_kit/tokens/app_typography.dart';

/// Lightweight syntax-highlighting controller for MCS-51 assembly.
class Mcs51SyntaxController extends TextEditingController {
  Mcs51SyntaxController({super.text});

  static final RegExp _tokenRe = RegExp(
    r'(;[^\n]*)|(\b[A-Za-z_][A-Za-z0-9_]*:)|(#[0-9A-Fa-f]+[HhBbDd]?|\b0[xX][0-9A-Fa-f]+|\b[0-9]+[HhBb]\b)|(\b(?:ORG|END|EQU|SET|BIT|DATA|CODE|DB|DW|DS)\b)|(\b(?:NOP|MOV|MOVC|MOVX|PUSH|POP|XCH|ADD|ADDC|SUBB|INC|DEC|MUL|DIV|DA|ANL|ORL|XRL|CLR|CPL|RL|RLC|RR|RRC|SWAP|SETB|SJMP|LJMP|AJMP|JMP|JZ|JNZ|JC|JNC|JB|JNB|JBC|CJNE|DJNZ|ACALL|LCALL|RET|RETI)\b)|(\b(?:A|B|C|AB|ACC|DPTR|SP|PSW|PC|P0|P1|P2|P3|TMOD|TCON|TH0|TL0|TH1|TL1|SCON|SBUF|IE|IP|PCON|R[0-7])\b)',
    caseSensitive: false,
  );

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final spans = <TextSpan>[];
    final src = text;
    var cursor = 0;

    for (final m in _tokenRe.allMatches(src)) {
      if (m.start > cursor) {
        spans.add(TextSpan(text: src.substring(cursor, m.start)));
      }
      Color color = const Color(0xFFE2E8F0);
      FontWeight weight = FontWeight.w500;
      if (m.group(1) != null) {
        color = const Color(0xFF64748B); // comment
      } else if (m.group(2) != null) {
        color = const Color(0xFFFBBF24); // label
        weight = FontWeight.w700;
      } else if (m.group(3) != null) {
        color = const Color(0xFF4ADE80); // immediate / hex literal
      } else if (m.group(4) != null) {
        color = const Color(0xFFC084FC); // directive
      } else if (m.group(5) != null) {
        color = const Color(0xFF2DD4BF); // opcode
        weight = FontWeight.w700;
      } else if (m.group(6) != null) {
        color = const Color(0xFF38BDF8); // register / SFR
      }
      spans.add(
        TextSpan(
          text: m.group(0),
          style: TextStyle(color: color, fontWeight: weight),
        ),
      );
      cursor = m.end;
    }
    if (cursor < src.length) {
      spans.add(TextSpan(text: src.substring(cursor)));
    }
    return TextSpan(style: style, children: spans);
  }
}

/// Mobile-first assembly editor with clickable breakpoint gutter, active-PC
/// highlight, syntax coloring, and quick symbol bar.
class AsmCodeEditor extends StatelessWidget {
  const AsmCodeEditor({
    super.key,
    required this.controller,
    required this.breakpoints,
    required this.activeLine,
    required this.onToggleBreakpoint,
  });

  final Mcs51SyntaxController controller;
  final Set<int> breakpoints;
  final int? activeLine;
  final ValueChanged<int> onToggleBreakpoint;

  static const _quickSymbols = [
    '#',
    ',',
    '@',
    ':',
    ';',
    r'$',
    'H',
    '    ',
    'MOV ',
    'A',
    'P1',
  ];

  void _insertSymbol(String symbol) {
    final val = controller.value;
    final sel = val.selection;
    final start = sel.isValid ? sel.start : val.text.length;
    final end = sel.isValid ? sel.end : val.text.length;
    final nextText = val.text.replaceRange(start, end, symbol);
    controller.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: start + symbol.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final lineCount = '\n'.allMatches(controller.text).length + 1;
    final displayLines = lineCount < 9 ? 9 : lineCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.scopeBg,
            borderRadius: AppRadius.brSm,
            border: Border.all(color: brand.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Clickable line-number & breakpoint gutter
              Container(
                width: 40,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: AppColors.scopeGrid)),
                ),
                child: Column(
                  children: List.generate(displayLines, (i) {
                    final lineNum = i + 1;
                    final hasBp = breakpoints.contains(lineNum);
                    final isCurrent = activeLine == lineNum;
                    return InkWell(
                      onTap: () => onToggleBreakpoint(lineNum),
                      child: Container(
                        height: 17.5,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        color: isCurrent
                            ? const Color(0xFF2DD4BF).withValues(alpha: 0.16)
                            : Colors.transparent,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (hasBp)
                              Container(
                                width: 6,
                                height: 6,
                                margin: const EdgeInsets.only(right: 3),
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Color(0xFFEF4444),
                                ),
                              ),
                            Text(
                              '$lineNum',
                              style: AppTypography.mono.copyWith(
                                fontSize: 10.5,
                                height: 1.0,
                                color: isCurrent
                                    ? const Color(0xFF2DD4BF)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  maxLines: null,
                  minLines: 9,
                  style: AppTypography.mono.copyWith(
                    fontSize: 12.5,
                    height: 1.4,
                    color: const Color(0xFFE2E8F0),
                  ),
                  decoration: const InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.all(12),
                    hintText: 'ORG 0000H\nMOV A, #55H\nMOV P1, A\nSJMP \$',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _quickSymbols
                .map(
                  (sym) => Padding(
                    padding: const EdgeInsets.only(right: 5),
                    child: InkWell(
                      borderRadius: AppRadius.brSm,
                      onTap: () => _insertSymbol(sym),
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 36, minHeight: 34),
                        padding: const EdgeInsets.symmetric(horizontal: 9),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: brand.surfaceCard,
                          borderRadius: AppRadius.brSm,
                          border: Border.all(color: brand.border),
                        ),
                        child: Text(
                          sym == '    ' ? 'TAB' : sym.trim(),
                          style: AppTypography.mono.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: brand.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}
