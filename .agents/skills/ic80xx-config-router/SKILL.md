---
name: ic80xx-config-router
description: 80xx IC Lab config-driven architecture, 3-file environment JSON layering, chip-variant gating, unified feature:subfeature identifiers, and router.json resolution.
---

# Config-Driven & Router-Driven Architecture Guide

80xx IC Lab separates **feature/chip/UI configuration**, **environment overrides**, and **navigation routes** into versioned JSON assets loaded at startup by `FeatureFlagService` (`lib/core/feature_flags/feature_flag_service.dart`) and `RouterConfigRegistry` (`lib/core/feature_flags/router_config.dart`).

## 1. Unified Feature & Sub-Feature Identifier Convention
- **Category ID**: `learn`, `simulator`, `calculators`, `settings`
- **Chip ID**: `8051`, `8052`, `at89s51`, `8031`, `8085a`, `8255a`, `8253` (enabled); `8086` (disabled by default)
- **Feature ID**: e.g., `pinout_explorer`, `internal_diagram`, `instruction_ref`, `asm_debugger`, `timer_lab`, `uart_lab`, `interrupt_lab`, `bus_timing`, `i8085_lab`, `i8255_lab`, `i8253_lab`, `scenarios`, `calculators`, `saved_experiments`, `quiz_hub`
- **Sub-Feature ID (Colon-Qualified)**: `<featureId>:<subFeatureKey>` (e.g., `asm_debugger:virtualBench`, `i8085_lab:interrupts`, `i8085_lab:intelHex`, `i8085_lab:isaRef`, `timer_lab:externalCounter`, `uart_lab:baudErrorMatrix`, `bus_timing:movxDemo`, `calculators:ledBudget`, `pinout_explorer:mistakesTip`)

Use `FeatureFlagService.instance`:
- `isEnabled('asm_debugger:virtualBench')` — automatically returns `false` if parent feature or category is disabled.
- `isChipEnabled('8051')` — checks whether a chip family entry is active in the merged config.
- `setEnabled(id, value)` — persists local override in `SharedPreferences` (`ic80xx_feature_flags_override_v1`) and notifies `ListenableBuilder` listeners.

## 2. Three-Tier Environment Config Layering (`assets/config/`)
Merged at startup via `FeatureFlagConfig.mergeJsonLayers(baseRaw, envRaw)`:
1. **`assets/config/all.json`**: base schema (`app`, `shell.destinations`, `layout`, `chips`, `categories`, `features`, `admob`).
2. **`assets/config/development.json`**: loaded when `!kReleaseMode` unless `--dart-define=APP_ENV=production` is passed.
3. **`assets/config/production.json`**: loaded when `kReleaseMode` or `--dart-define=APP_ENV=production`.

Deep-merge matches `categories[]`, `chips[]`, `features[]`, and `shell.destinations[]` by `id`, and `admob.ads[]` by `<type>::<page>`.

## 3. Router-Driven Navigation (`assets/config/router.json`)
- All screen routes live exclusively in `assets/config/router.json` (never duplicate `"route"` inside `all.json`).
- Resolve paths via `FeatureFlagService.instance.resolveRoute(id)` or `RouterConfigRegistry.pathFor(id)`.
- `AppRouter.createRouter(initialLocation: ...)` builds isolated `GoRouter` instances for leak-free widget tests; disabled features render `Feature Disabled` `AppEmptyState`.

## 4. Checklist When Adding a New Chip, Lab Mode, or Calculator
1. Add entry to `assets/config/all.json` (`chips[]` or `features[]` with nested `features` carrying `<featureId>:<subKey>`).
2. Register route in `assets/config/router.json`, `_defaultRoutes` in `router_config.dart`, and `AppRouter` (`_guardFeature`).
3. Gate optional UI panels with `ListenableBuilder(listenable: FeatureFlagService.instance, ...)`.
4. Update unit tests (`test/core/feature_flags/`), widget automation (`test/automation/`), and this skill in the same PR.
