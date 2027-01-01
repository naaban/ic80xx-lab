---
name: ic80xx-release-strategy
description: Branching model, versioned release branches, oracle.large GitHub Actions runner, tag-to-track release strategy (aN/bN/rN), 8051.jks signing hygiene, R8/16 KB ELF gates, and Play Console deploy freeze rules for 80xx IC Lab.
---

# Release Strategy & Android Packaging Guide

**80xx IC Lab** uses a **versioned release branch + tag-channel strategy** for Android releases of **`com.nortons.a8051microcontroller`** signed with `8051.jks` (alias `nortons`).

## 1. Branching & Tag-to-Track Mapping
| Branch | Purpose |
|---|---|
| `main` | Production-ready source of truth |
| `develop` | Integration branch for feature & fix PRs |
| `release/ic80xx_lab_<version>` | Stabilized release branch — **cut a new branch whenever the semantic version changes** (keep prior shipped branches untouched) |
| `<type>/<issue-id>-<slug>` | Issue-linked feature, fix, test, chore branches |

| Tag Pattern | Play Console Track | Android `versionCode` | Pre-release on GitHub? |
|---|---|---|---|
| `aN` (e.g., `a1`) | `internal` | `10000 + N` | Yes |
| `bN` (e.g., `b1`) | `alpha` (Closed testing) | `20000 + N` | Yes |
| `rN` (e.g., `r1`) | `production` | `30000 + N` | No |

- **Current active release line:** **`2.0.1+30002`** on **`release/ic80xx_lab_2.0.1`**.
- **Previous shipped release:** **`v2.0.0+30001`** on **`release/ic80xx_lab_2.0.0`** (keep frozen as shipped history).

When bumping the version, update **all** of these together:
- `pubspec.yaml` (`version: <ver>+<code`)
- `assets/config/all.json` (`"version"`)
- `lib/features/settings/presentation/about_screen.dart`
- `lib/features/settings/presentation/settings_screen.dart`
- `.github/ISSUE_TEMPLATE/feature.yml` & `.github/ISSUE_TEMPLATE/release.yml` (default release branch)
- This skill (`ic80xx-release-strategy/SKILL.md`) and `.agents/rules/ic80xx-engineering-workflow.md`

## 2. Signing Hygiene & R8 Rules (`8051.jks`)
- **Keystore file**: `8051.jks` (`JKS`, alias `nortons`, `CN=Padmanaban TR, O=Nortons`, valid Aug 12, 2017 – Aug 6, 2042).
- **Expected SHA-256 fingerprint**: `92:79:DA:5D:83:25:98:1A:42:6C:42:CB:CC:DE:BF:06:FB:06:F7:13:65:89:F2:75:53:C0:65:FE:57:7C:6D:D0`.
- **Never** commit `8051.jks`, `android/key.properties`, or passwords.
- Local release builds use git-ignored `android/key.properties` or env vars (`IC80XX_STORE_FILE`, `IC80XX_STORE_PASSWORD`, `IC80XX_KEY_ALIAS`, `IC80XX_KEY_PASSWORD`).
- R8 shrinking (`isMinifyEnabled = true`) requires `-dontwarn com.google.android.play.core.{splitcompat,splitinstall,tasks}.**` in `android/app/proguard-rules.pro` for unused Flutter deferred-component references.
- CI **`production` environment Secrets**: `GCP_SERVICE_ACCOUNT_JSON`, `ANDROID_KEYSTORE` (base64 `8051.jks`), `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS` (`nortons`), optional `GH_PAT`.
- CI **`production` environment Variables**: `FIREBASE_PROJECT_ID` (`jeevlabs-eea86`), `ENABLE_PLAY_UPLOAD` (`false`), `PRODUCTION_DEPLOY_FROZEN` (`true`).

## 3. GitHub Actions Runner (`oracle.large`)
Release builds (`release-build.yml`) and self-hosted CI (`analyze-and-test`) run on **`ic80xx-oracle-runner`** hosted on `oracle.large` (Docker image `suh-github-runner:local`, labels `self-hosted,linux,arm64,flutter,docker`, compose file `/home/ubuntu/projects/ic80xx-lab/docker/github-runner/docker-compose.oracle.yml`).

Operational checks:
- Confirm runner is online in `GET /repos/naaban/ic80xx-lab/actions/runners`.
- **Fresh Docker volume permission fix:** if a job fails immediately with `UnauthorizedAccessException: Access to '/home/runner/actions-runner/_work/_tool' is denied`, run:
  ```bash
  ssh oracle.large "docker exec -u root ic80xx-github-runner chown -R runner:runner /home/runner/.pub-cache /home/runner/.gradle /home/runner/actions-runner/_work"
  ```
- Cancel stale queued `CI` runs before dispatching `release-build.yml` so the single runner starts the release build immediately.
- Cold ARM64 `bundleRelease` builds take ~15–20 min (due to `qemu-binfmt` x86_64 `gen_snapshot`/`aapt2`); warm Gradle/pub cache runs are faster.
- Gradle JVM heap is capped to **2 GB** (`-Xmx2G -XX:MaxMetaspaceSize=1G -XX:ReservedCodeCacheSize=256m`) in both `android/gradle.properties` and `/home/runner/.gradle/gradle.properties` so `ic80xx-oracle-runner` shares `oracle.large` RAM safely alongside other active runners.

## 4. Pre-Release Quality & Compliance Gates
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

## 5. Play Console Deploy Freeze (Mandatory Safety Default)
- Default `workflow_dispatch` uses `dry_run: true` and `play_status: draft`.
- Play upload runs only when ALL hold: `dry_run != 'true'`, `vars.ENABLE_PLAY_UPLOAD == 'true'`, `vars.PRODUCTION_DEPLOY_FROZEN != 'true'`, and `secrets.GCP_SERVICE_ACCOUNT_JSON` is set.
- **Unfreeze → Verify → Re-freeze:** only flip `ENABLE_PLAY_UPLOAD=true` and `PRODUCTION_DEPLOY_FROZEN=false` after explicit owner approval for that release; immediately restore `ENABLE_PLAY_UPLOAD=false` and `PRODUCTION_DEPLOY_FROZEN=true` once the live Play track is verified.

## 6. Step-by-Step Release Branch Checklist
1. Open a release tracking issue using `.github/ISSUE_TEMPLATE/release.yml`.
2. Cut a **new** release branch whenever the semantic version changes: `git checkout -b release/ic80xx_lab_<new-version> <base-branch>` (current line: **`release/ic80xx_lab_2.0.1`**).
3. Target feature/fix PRs for that version at `release/ic80xx_lab_<version>` and merge cleanly after the 4-angle review gate.
4. Bump version strings (`pubspec.yaml`, `assets/config/all.json`, `about_screen.dart`, `settings_screen.dart`, issue templates, skills) and pass pre-release gates.
5. Verify `ic80xx-oracle-runner` is online on `oracle.large`, unfreeze prod env vars (if owner approved upload), and dispatch `.github/workflows/release-build.yml` on `release/ic80xx_lab_<version>`.
6. Verify GitHub Release artifact, live Play Console track status/versionCode, and **re-freeze** `ENABLE_PLAY_UPLOAD=false` / `PRODUCTION_DEPLOY_FROZEN=true`.
7. Sync `release/ic80xx_lab_<version>` back into `main` and `develop` when ready.
