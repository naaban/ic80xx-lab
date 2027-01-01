# IC80XX-Lab - Task List

## Project Overview
- **App Name:** 80xx IC Lab (8051 Microcontroller & 80XX Lab)
- **Package Name (`applicationId`):** `com.nortons.a8051microcontroller` (existing Play Store listing — do not change)
- **Dart Package Name:** `ic80xx_lab`
- **Repository:** `git@github.com:naaban/ic80xx-lab.git`
- **Firebase Hosting Site:** `80xx-lab` (project `jeevlabs-eea86`)
- **Framework:** Flutter (Android only)
- **Release Signing:** `8051.jks` (alias `nortons`, SHA-256 `92:79:DA:5D:83:25:98:1A:42:6C:42:CB:CC:DE:BF:06:FB:06:F7:13:65:89:F2:75:53:C0:65:FE:57:7C:6D:D0`)

## Branching & Release Mapping
| Tag | Release Branch | Play Console Track | Version Code Range |
|-----|---------------|--------------------|-------------------|
| `aN` | `release/ic80xx_lab_2.0.0` | Internal testing | `10000 + N` |
| `bN` | `release/ic80xx_lab_2.0.0` | Closed testing (alpha) | `20000 + N` |
| `rN` | `release/ic80xx_lab_2.0.0` | Production | `30000 + N` |

## GitHub Environment (`production`) Secrets & Variables
| Type | Name | Purpose / Value |
|------|------|-----------------|
| Secret | `GCP_SERVICE_ACCOUNT_JSON` | Service account JSON for `jeevlabs-eea86` |
| Secret | `ANDROID_KEYSTORE` | Base64-encoded `8051.jks` |
| Secret | `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| Secret | `ANDROID_KEY_PASSWORD` | Private key password |
| Secret | `ANDROID_KEY_ALIAS` | `nortons` |
| Secret | `GH_PAT` | Optional token for `pr-issue-automation.yml` |
| Variable | `FIREBASE_PROJECT_ID` | `jeevlabs-eea86` |
| Variable | `ENABLE_PLAY_UPLOAD` | `false` (frozen by default) |
| Variable | `PRODUCTION_DEPLOY_FROZEN` | `true` (frozen by default) |

## Planned Milestones (Sync with `./scripts/sync_issues_from_task_list.sh --dry-run`)

| # | Title | Suggested Branch | Priority | Type |
|---|-------|-----------------|----------|------|
| 1 | chore: bootstrap governance, skills, hooks, and CI workflows | chore/1-bootstrap-governance | P0 | chore |
| 2 | chore: scaffold Android-only Flutter app with 8051.jks signing hygiene | chore/2-scaffold-flutter-android | P0 | chore |
| 3 | feat: 3-layer JSON config, chip flags, and router registry | feat/3-config-router-core | P0 | feature |
| 4 | feat: decoupled UI kit, lab theme, and adaptive 4-tab shell | feat/4-ui-kit-lab-theme | P0 | feature |
| 5 | feat: pure-Dart MCS-51 assembler and cycle-accurate VM engine | feat/5-mcs51-vm-engine | P0 | feature |
| 6 | feat: Timer, UART/Baud, Interrupt, and Bus Timing simulation engines | feat/6-peripheral-timing-engines | P0 | feature |
| 7 | feat: hardware engineering calculators (delay, baud, RC reset, LED budget, bit addr) | feat/7-hardware-calculators | P1 | feature |
| 8 | feat: Learn hub (DIP-40 pinout, block diagram, ISA reference, modes, quiz) | feat/8-learn-hub-modules | P1 | feature |
| 9 | feat: ASM debugger, virtual port bench, and logic analyzer UI | feat/9-debugger-bench-la-ui | P0 | feature |
| 10 | feat: Timer, UART, Interrupt interactive lab screens | feat/10-peripheral-lab-screens | P0 | feature |
| 11 | feat: curated scenarios, fault demos, saved experiments, and settings | feat/11-scenarios-saved-settings | P1 | feature |
| 12 | test: 3-layer unit, UI kit 360dp Light/Dark, and widget E2E automation | test/12-three-layer-automation | P0 | test |
| 13 | release: verify 8051.jks signing and 16 KB ELF alignment | build/13-release-verification | P0 | release |
| 14 | feat: enable 8085A, 8086, 8255A, and 8253 companion chips (Phase 2/3) | feat/14-80xx-family-expansion | P2 | feature |
