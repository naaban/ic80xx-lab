---
name: ic80xx-mobile
description: 80xx IC Lab Flutter mobile architecture, pure-Dart simulation isolation, 8051.jks signing hygiene, and 3-layer test conventions.
---

# 80xx IC Lab Mobile Guide

## 1. Architecture Boundaries
- `lib/core/` — typed JSON config, `FeatureFlagService`, `RouterConfigRegistry`, `SharedPreferences` settings provider.
- `lib/ui_kit/` — decoupled design system tokens, theme extension, shell, and reusable primitives (no `lib/core/` imports).
- `lib/features/simulator/domain/` — **pure Dart** (zero Flutter imports): MCS-51 assembler (`DB`/`DW`/`DS`/`EQU`/`SET`/`BIT`/`DATA`/`CODE`), Intel HEX codec, disassembler, cycle-accurate VM (Step Back ring buffer, Step Over, delta trace, coupled Timer 0 ticking, infinite-loop step-budget watchdog), Virtual Bench v2 models (LEDs, switches, HD44780 16×2 LCD 4/8-bit, 7-seg CA/CC, 4×4 keypad, stepper motor, UART terminal), Timer/UART/Interrupt/Bus Timing engines, engineering calculators, and curated scenarios.
- `lib/features/*/presentation/` — Riverpod providers and screens consuming domain engines and `lib/ui_kit/`.
- `lib/features/simulator_8085/domain/` — **pure Dart** Intel 8085A 2-pass assembler, real-opcode VM (`S/Z/AC/P/CY`, `INX/DCX` no-flag rule, `INR/DCR` CY-preserved, `DAD` CY-only, `TRAP`/`RST 7.5/6.5/5.5`/`SIM`/`RIM`, `IN`/`OUT` space, `IO/M# · S1 · S0` cycle decode, Step Back, Intel HEX export), disassembler, and 6 scenarios.
- `lib/features/learn/domain/i8085_learn_data.dart` — exact 40-pin Intel 8085A DIP-40 pinout, status decoding table, and searchable ISA reference.
- `lib/features/simulator_8255/domain/` & `lib/features/learn/domain/i8255_learn_data.dart` — pure-Dart Intel 8255A PPI control-word engine (Mode 0/1/2, BSR `D7=0`, active-HIGH `RESET` → `9BH`, write-only CW guard), register decode table, and exact 40-pin DIP-40 pinout.
- `lib/features/simulator_8253/domain/` & `lib/features/learn/domain/i8253_learn_data.dart` — pure-Dart Intel 8253/8254 PIT control-word engine (Modes 0–5 waveforms, `0000`=`65536`/`10000`, odd-N Mode 3 duty, `SC=11` Read-Back note), and exact 24-pin DIP-24 pinout.
- `lib/app/` — `Ic80xxLabApp` and isolated `AppRouter.createRouter()`.

## 2. Electronics Accuracy & Safety Rules
- Model classic NMOS/HMOS **12-clock machine cycle** (`T_mc = 12 / f_osc`).
- Verify `PSW` flags (`CY`, `AC`, `OV`, `P`) on arithmetic/logical instructions.
- Model **Port 0 open-drain** (external pull-up warning) and **P1–P3 quasi-bidirectional** current sinking (`I_OL`) vs weak sourcing.
- Highlight **UART baud error** (`11.0592 MHz` = `0.00%`, `12 MHz` ≈ `8.51%` at 9600 bps, warn when `|error| > 2%`).
- Clamp/validate extreme inputs (`f_osc <= 0`, `R <= 0`, `C <= 0`) and enforce a VM step watchdog so malformed loops (`SJMP $`) never freeze the UI thread.

## 3. Signing Hygiene (`8051.jks`)
- Package name (`applicationId` / `namespace`): `com.nortons.a8051microcontroller`.
- Keep `8051.jks` untouched and git-ignored; never commit `android/key.properties` or passwords.
- Use JDK 17 for local Android Gradle builds (`JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64`).

## 4. Three-Layer Test Conventions
1. Pure-Dart unit tests (`test/core/`, `test/features/simulator/domain/`).
2. UI Kit & `360px` Light/Dark widget tests (`test/ui_kit/`).
3. Widget E2E automation (`test/automation/`) using `AppRouter.createRouter(initialLocation: ...)` and mocked `SharedPreferences`.
