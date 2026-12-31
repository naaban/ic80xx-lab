---
name: ic80xx-testing
description: Multi-layer testing guide for IC80XX-Lab — pure-Dart simulation unit tests, UI Kit Light/Dark & 360px overflow tests, and widget E2E automation.
---

# IC80XX-Lab Testing Guide

## Mandatory Co-Evolution Rule
Whenever ANY instruction semantics, timer/UART/interrupt/bus math, calculator formula, route, copy, layout, or feature flag changes, update the matching unit tests, UI Kit tests, `test/automation/`, and affected `.agents/skills/*/SKILL.md` files in the **same PR**.

## 1. Test Pyramid
1. **Core & Simulation Engine Unit Tests (`test/core/`, `test/features/simulator/domain/`)**:
   - Config 3-layer deep-merge, chip flags, colon-qualified inheritance, `router.json` resolution.
   - Assembler (labels, `ORG`, `DB`, `EQU`, syntax errors), VM instructions (`CY/AC/OV/P`, banks, stack, `DJNZ`, `MUL/DIV`, `DA A`, `MOVC`/`MOVX`, step watchdog).
   - Timer Modes 0–3, UART baud % error (`11.0592 MHz` vs `12 MHz`), Interrupt preemption & `RETI` warning, Bus timing (`ALE`/`PSEN#`/`RD#`/`WR#`).
   - Calculators (delay loops, `TH:TL` reload, RC reset, crystal `C_L`, LED sink budget, byte↔bit address).
2. **UI Kit & Overflow Tests (`test/ui_kit/ui_kit_test.dart`)**:
   - Light & Dark themes (`BrandThemeExtension`), `AppColors.adaptForDark` luminance `>= 0.18`, `>= 40–44dp` hit targets, `360px` width at `1.15×`–`1.3×` text scale.
3. **Widget E2E Automation (`test/automation/app_automation_test.dart`)**:
   - Isolated `AppRouter.createRouter(initialLocation: ...)` per test.
   - Mocked `SharedPreferences.setMockInitialValues({})` overridden in `ProviderScope`.
   - Never rely on `Future.delayed`; use `pump()` / `pumpAndSettle()` and `scrollUntilVisible`.

## 2. Commands
```bash
# Offline script self-tests
./scripts/test_parse_release_tag.sh
./scripts/test_sync_issues_from_task_list.sh

# Static analysis & full test suite
flutter analyze
flutter test --reporter=compact
```
