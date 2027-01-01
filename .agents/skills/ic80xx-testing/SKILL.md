---
name: ic80xx-testing
description: Multi-layer testing guide for 80xx IC Lab — pure-Dart simulation & Senior-EE datasheet unit tests, UI Kit Light/Dark & 360px overflow tests, widget E2E, and on-device Android E2E automation.
---

# 80xx IC Lab Testing Guide

## Mandatory Co-Evolution Rule
Whenever ANY instruction semantics, timer/UART/interrupt/bus math, virtual peripheral behavior, calculator formula, route, copy, layout, or feature flag changes, update the matching unit tests, UI Kit tests, `test/automation/`, `automation/mobile/specs/*.mjs`, and affected `.agents/skills/*/SKILL.md` files in the **same PR**.

## 1. Test Pyramid
1. **Core & Simulation Engine Unit Tests (`test/core/`, `test/features/simulator/domain/`)**:
   - Config 3-layer deep-merge, chip flags, colon-qualified inheritance, `router.json` resolution.
   - Assembler (labels, `ORG`, `DB`, `DW`, `DS`, `EQU`, `SET`, `BIT`, `DATA`, `CODE`, syntax errors), machine-code encoder, Intel HEX import/export (`:00000001FF`), disassembler round-trips.
   - VM instructions (`CY/AC/OV/P`, banks, stack, `DJNZ`, `MUL/DIV`, `DA A`, `MOVC`/`MOVX`, Step Back ring buffer, Step Over, delta trace, coupled Timer 0 ticking, step watchdog).
   - Virtual Bench v2 (switches, HD44780 16×2 LCD 4/8-bit, 7-seg CA/CC, 4×4 keypad, stepper motor — including ignoring `P2=0xFF` reset state so no false opposing-coil fault fires — UART terminal).
   - Timer Modes 0–3, UART baud % error (`11.0592 MHz`: `SMOD=0` exact through `9600 bps`, `SMOD=1` required for `19200`/`57600 bps`, vs `12 MHz`), Interrupt preemption & `RET` vs `RETI` warning, Bus timing (`ALE`/`PSEN#`/`RD#`/`WR#`).
   - Calculators (delay loops, `TH:TL` reload, RC reset, crystal `C_L`, LED sink budget, byte↔bit address).
   - Senior-EE datasheet audit (`test/features/simulator/domain/senior_ee_verification_test.dart`).
2. **UI Kit & Overflow Tests (`test/ui_kit/ui_kit_test.dart`)**:
   - Light & Dark themes (`BrandThemeExtension`), `AppColors.adaptForDark` luminance `>= 0.18`, `>= 40–44dp` hit targets, `360px` width at `1.15×`–`1.3×` text scale.
3. **Widget E2E Automation (`test/automation/app_automation_test.dart`)**:
   - Isolated `AppRouter.createRouter(initialLocation: ...)` per test.
   - Mocked `SharedPreferences.setMockInitialValues({})` overridden in `ProviderScope`.
   - Never rely on `Future.delayed`; use `pump()` / `pumpAndSettle()` and `scrollUntilVisible`.
4. **On-Device Android E2E Automation (`automation/mobile/specs/*.mjs`)**:
   - Syntax check: `npm --prefix automation run check`
   - Full suite / targeted module: `npm --prefix automation run test:mobile:skip-install` or `node automation/mobile/test-ic80xx-mobile-e2e.mjs --skip-install --only=lab`
   - Asserts zero false stepper coil fault on reset, Virtual Bench tabs, HEX/Disasm round-trips, `RET` vs `RETI` warning, Bus Timing cursor, and zero fatal `logcat` errors.

## 2. Commands
```bash
# Offline script self-tests
./scripts/test_parse_release_tag.sh
./scripts/test_sync_issues_from_task_list.sh

# Static analysis & full test suite
flutter analyze
flutter test --reporter=compact
```
