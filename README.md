# IC80XX-Lab (`com.nortons.a8051microcontroller`)

An offline-first **Android Flutter application** for learning, analyzing, and interactively simulating the **Intel 80XX family** — anchored by **8051 / 8052 / AT89S51 / 8031** in Phase 1, with config-gated extensibility for **8085A**, **8086**, **8255A PPI**, and **8253/8254 PIT**.

> Existing Google Play package name (`applicationId` / `namespace`): **`com.nortons.a8051microcontroller`** (Dart package: `ic80xx_lab`, signed with `8051.jks`, alias `nortons`).

## Features (Phase 1 — MCS-51 / 8051 Family)
- **Interactive DIP-40 Pinout Explorer** — switch between `8051`, `8052`, `AT89S51`, and `8031` variants; inspect alternate functions (`P3`), electrical types (open-drain `P0`, quasi-bidirectional `P1–P3`), TTL thresholds, and common wiring mistakes.
- **Internal Block Diagram** — tap-to-inspect Harvard architecture, ALU, ACC/B, PSW flags, DPTR, SP, PC, 4 register banks, IRAM/SFR map, and 12-clock divider.
- **Searchable Instruction Set & Modes Guide** — filter MCS-51 opcodes by group, bytes, machine cycles, and affected PSW flags.
- **ASM Step Debugger & Virtual Port Bench** — pure-Dart subset assembler & cycle-accurate VM with Run/Pause/Step Instruction/Step Cycle/Reset, breakpoints, step watchdog, live SFR/PSW diff highlighting, IRAM hex dump (`20H–2FH` bit-addressable zone & stack collision warning), 8× LED bar (active-LOW sink vs weak active-HIGH source), toggle switches, 7-segment display, and virtual UART console.
- **Timer / Counter Hardware Lab** — interactive `TMOD`/`TCON` bit toggles, Modes 0–3 rollover animation, external counter pulses, and period/frequency readouts.
- **Serial UART & Baud Rate Lab** — `SCON`/`PCON.SMOD` controls, exact baud error % (`11.0592 MHz` `0.00%` vs `12 MHz` `8.51%` framing-error warning), and live bit-level frame timing diagram.
- **Interrupt Priority & Vector Lab** — `IE`/`IP` bit toggles, live `INT0#`/`TF0`/`INT1#`/`TF1`/`RI`/`TI` injection, preemption vs polling order, vector jump animation, and `RET` vs `RETI` warning.
- **External Bus & Timing Logic Analyzer** — multi-channel `CustomPainter` waveforms (`XTAL2`, `ALE`, `PSEN#`, `RD#`, `WR#`, `AD0–AD7` diamond bus, `A8–A15`) for internal fetch, `EA#=0` ROMless `8031` fetch, and `MOVX` skipped `ALE`.
- **Hardware Design Calculators** — `DJNZ` nested delay loop generator (copy-ready ASM), `THx:TLx` & baud solver, RC power-on reset & crystal load caps, LED current & AT89C51 package sink budget, and byte ↔ bit address converter.
- **Scenarios Lab, Quiz & Saved Experiments** — 10 curated healthy/fault demos, 12 senior-EE quiz questions, and local `SharedPreferences` snapshots.
- **Config-Driven Architecture** — 3-layer JSON config (`assets/config/all.json` + `{development,production}.json`), `router.json` resolution, decoupled Light/Dark Lab UI Kit (`lib/ui_kit/`), and runtime Feature Flags inspector.

## Development & Verification
```bash
# Install dependencies & Git hooks (Husky)
flutter pub get
npm install

# Script self-tests & dry-run issue sync
./scripts/test_parse_release_tag.sh
./scripts/test_sync_issues_from_task_list.sh
./scripts/sync_issues_from_task_list.sh --dry-run --file projects/TASK_LIST.md

# Static analysis & full test suite
flutter analyze
flutter test --reporter=compact

# Build & run on connected Android device (JDK 17)
JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64 flutter run
```

## Android Release Signing & Secrets
- **Never commit** `8051.jks`, `android/key.properties`, or signing passwords.
- Copy [android/key.properties.example](android/key.properties.example) to `android/key.properties` locally (git-ignored), or provide `IC80XX_STORE_FILE`, `IC80XX_STORE_PASSWORD`, `IC80XX_KEY_ALIAS`, and `IC80XX_KEY_PASSWORD` via env vars.
- Release tags on `release/ic80xx_lab_2.0.0`: `aN` → `internal` (`10000+N`), `bN` → `alpha` (`20000+N`), `rN` → `production` (`30000+N`).
- Always verify signer SHA-256 and run `./scripts/verify_16kb_alignment.sh build/app/outputs/bundle/release/app-release.aab` before uploading. Play deploys remain frozen (`dry_run: true`, `draft`) unless explicitly authorized.

## Safety Disclaimer
Educational simulation only. Always verify ratings, tolerances, current limits, and timing against manufacturer datasheets before assembling real hardware.
