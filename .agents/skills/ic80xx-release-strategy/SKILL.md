---
name: ic80xx-release-strategy
description: Branching model, tag-to-track release strategy (aN/bN/rN), 8051.jks Android signing hygiene, 16 KB ELF alignment verification, and Play Console deploy freeze rules for IC80XX-Lab.
---

# Release Strategy & Android Packaging Guide

IC80XX-Lab uses a **single release branch + tag-channel strategy** for Android releases of **`com.nortons.a8051microcontroller`** signed with `8051.jks` (alias `nortons`).

## 1. Branching & Tag-to-Track Mapping
| Branch | Purpose |
|---|---|
| `main` | Production-ready source of truth |
| `develop` | Integration branch for feature & fix PRs |
| `release/ic80xx_lab_<version>` | Stabilized release candidate branch |
| `<type>/<issue-id>-<slug>` | Issue-linked feature, fix, test, chore branches |

| Tag Pattern | Play Console Track | Android `versionCode` | Pre-release on GitHub? |
|---|---|---|---|
| `aN` (e.g., `a1`) | `internal` | `10000 + N` | Yes |
| `bN` (e.g., `b1`) | `alpha` (Closed testing) | `20000 + N` | Yes |
| `rN` (e.g., `r1`) | `production` | `30000 + N` | No |

Baseline version line: **`2.0.0+10001`** on **`release/ic80xx_lab_2.0.0`**.

## 2. Signing Hygiene (`8051.jks`)
- **Keystore file**: `8051.jks` (`JKS`, alias `nortons`, `CN=Padmanaban TR, O=Nortons`, valid Aug 12, 2017 – Aug 6, 2042).
- **Expected SHA-256 fingerprint**: `92:79:DA:5D:83:25:98:1A:42:6C:42:CB:CC:DE:BF:06:FB:06:F7:13:65:89:F2:75:53:C0:65:FE:57:7C:6D:D0`.
- **Never** commit `8051.jks`, `android/key.properties`, or passwords.
- Local release builds use git-ignored `android/key.properties` or env vars (`IC80XX_STORE_FILE`, `IC80XX_STORE_PASSWORD`, `IC80XX_KEY_ALIAS`, `IC80XX_KEY_PASSWORD`).
- CI **`production` environment Secrets**: `GCP_SERVICE_ACCOUNT_JSON`, `ANDROID_KEYSTORE` (base64 `8051.jks`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS` (`nortons`), optional `GH_PAT`.
- CI **`production` environment Variables**: `FIREBASE_PROJECT_ID` (`jeevlabs-eea86`), `ENABLE_PLAY_UPLOAD` (`false`), `PRODUCTION_DEPLOY_FROZEN` (`true`).

## 3. Pre-Release Quality & Compliance Gates
1. `flutter analyze && flutter test --reporter=compact`
2. `./scripts/test_parse_release_tag.sh && ./scripts/test_sync_issues_from_task_list.sh`
3. Verify signer fingerprint:
   ```bash
   keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab | grep -E "Owner:|Issuer:|Valid from:|SHA256:"
   ```
4. Verify 16 KB ELF page-size alignment:
   ```bash
   ./scripts/verify_16kb_alignment.sh build/app/outputs/bundle/release/app-release.aab
   ```

## 4. Play Console Deploy Freeze (Mandatory Safety Default)
- Default `workflow_dispatch` uses `dry_run: true` and `play_status: draft`.
- Play upload runs only when ALL hold: `dry_run != 'true'`, `vars.ENABLE_PLAY_UPLOAD == 'true'`, `vars.PRODUCTION_DEPLOY_FROZEN != 'true'`, and `secrets.GCP_SERVICE_ACCOUNT_JSON` is set.

## 5. Step-by-Step Release Branch Checklist
1. Open a release tracking issue using `.github/ISSUE_TEMPLATE/release.yml`.
2. Keep an active release branch synced with `develop`: `git checkout -b release/ic80xx_lab_<version> develop` (current line: **`release/ic80xx_lab_2.0.1`**).
3. Target feature/fix PRs for that version at `release/ic80xx_lab_<version>` and merge cleanly after the 4-angle review gate.
4. Update `version:` in `pubspec.yaml` and release notes.
5. Run CI / local dry-run release build & verify `8051.jks` signer SHA-256 fingerprint + 16 KB ELF alignment.
6. Tag the verified commit (`a1` for internal, `b1` for closed testing, `r1` for production) and push the tag.
7. After verification, merge `release/ic80xx_lab_<version>` back into `main` and `develop` before cutting the next release branch.
