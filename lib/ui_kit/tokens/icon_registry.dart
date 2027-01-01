import 'package:flutter/material.dart';

/// Canonical icon registry converting config-driven JSON icon strings
/// into Material [IconData] without duplicating switch blocks across screens.
class IconRegistry {
  IconRegistry._();

  static const Map<String, IconData> _icons = {
    'home': Icons.home_rounded,
    'home_outlined': Icons.home_outlined,
    'school': Icons.school_rounded,
    'school_outlined': Icons.school_outlined,
    'developer_board': Icons.developer_board_rounded,
    'developer_board_outlined': Icons.developer_board_outlined,
    'settings': Icons.settings_rounded,
    'settings_outlined': Icons.settings_outlined,
    'memory': Icons.memory_rounded,
    'account_tree': Icons.account_tree_outlined,
    'code': Icons.code_rounded,
    'menu_book': Icons.menu_book_outlined,
    'quiz': Icons.quiz_outlined,
    'terminal': Icons.terminal_rounded,
    'timer': Icons.timer_outlined,
    'swap_horiz': Icons.swap_horiz_rounded,
    'bolt': Icons.bolt_rounded,
    'graphic_eq': Icons.graphic_eq_rounded,
    'science': Icons.science_outlined,
    'calculate': Icons.calculate_rounded,
    'bookmark': Icons.bookmark_outline_rounded,
    'tune': Icons.tune_rounded,
    'cable': Icons.cable_rounded,
    'info': Icons.info_outline_rounded,
    'widgets': Icons.widgets_outlined,
  };

  static IconData resolve(
    String name, {
    IconData fallback = Icons.widgets_outlined,
  }) =>
      _icons[name] ?? fallback;
}
