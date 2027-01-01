---
name: ic80xx-ui
description: Design system tokens, BrandThemeExtension, AppColors.adaptForDark contrast rules, tabular hex/register typography, and DIP-40 / Logic Analyzer UI rules for 80xx IC Lab.
---

# 80xx IC Lab UI Kit Guide

## 1. Design System & Tokens (`lib/ui_kit/tokens/`)
- **Palette**: Lab Teal primary (`#0F766E` light / `#2DD4BF` dark), Signal Amber secondary (`#D97706` light / `#FBBF24` dark), Logic High Green (`#16A34A` / `#4ADE80`), Fault Red (`#DC2626` / `#F87171`), Info Slate/Blue (`#0284C7` / `#38BDF8`).
- **Dark Surface Hierarchy**: `#0B1117` (`bg`) → `#121B24` (`surface`) → `#192430` (`surfaceCard`) → `#263544` (`border`).
- **Typography (`AppTypography`)**:
  - Static styles stay colorless so they inherit theme ink.
  - Always apply `AppTypography.tabular` (`FontFeature.tabularFigures()`) or `AppTypography.mono` on hex dumps, registers, SFR bit strips, pin numbers, cycles, `µs`, baud rates, and `%` errors.
- **Reduced Motion**: use `AppMotion.durationOf(context, ...)` so `MediaQuery.disableAnimations` is respected.
- **Local UI/UX Reference**: query `python3 .agents/skills/ui-ux-pro-max-skill/src/ui-ux-pro-max/scripts/search.py --stack flutter` before major screen redesigns.

## 2. Dark Mode Icon & Contrast Rule
- Wrap tinted icon/badge colors with:
  ```dart
  final tint = AppColors.adaptForDark(rawColor, isDark: context.brand.isDark);
  ```
- Maintain `computeLuminance() >= 0.18` on dark card surfaces (`#121B24`).

## 3. UI Kit Layering, Reusable Components & Responsive Rules
- `lib/ui_kit/` must have **zero** imports from `package:ic80xx_lab/core/` or Firebase.
- Prefer dynamic reusable components over screen-local duplication:
  - `IconRegistry.resolve(name)` (`lib/ui_kit/tokens/icon_registry.dart`) maps JSON config icon strings to `IconData`.
  - `FeatureActionTile` & `DynamicFeatureGrid` (`lib/ui_kit/widgets/lab_components.dart`) render Home/Learn/Lab/Settings cards directly from `FeatureFlagService`.
  - `OptionChipGroup<T>`, `SliderParameterControl`, and `CrystalFrequencyPicker` drive all mode, crystal, baud, chip, theme, and calculator selectors.
- Touch targets `>= 40–44dp` (no `VisualDensity.compact` on `IconButton`).
- `360px` phone width with `1.0×`–`1.3×` text scale must render zero RenderFlex overflows.
- DIP-40 package views must render scrollable/scalable pin rails cleanly so pin labels never collide on small screens.
- Logic Analyzer `CustomPainter` traces must use distinct signal colors + `HIGH`/`LOW`/Bus-Diamond notation so traces remain distinguishable even for colorblind users.
- Adaptive shell (`Ic80xxShell`): 4-tab floating pill nav (`Home`, `Learn`, `Lab`, `Settings`) on phones (`xs`/`sm`) and `NavigationRail` on `md+`.
