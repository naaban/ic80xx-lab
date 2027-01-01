---
name: ic80xx-play-store
description: Unified repo-as-source-of-truth workflow for 80xx IC Lab Google Play Store ASO listing text, icon, feature graphic, and screenshots synced automatically via GitHub Actions.
---

# 80xx IC Lab — Unified Play Store Listing & Assets Guide

All Google Play Store text and graphics for **`com.nortons.a8051microcontroller`** (**`80xx IC Lab`**) live under **`release/play_store/`** and sync automatically via ONE workflow: **`.github/workflows/play-store-assets.yml`** (backed by **`scripts/upload_play_store_assets.py`**, pure Python stdlib + `openssl`).

> **Safety Boundary:** `play-store-assets.yml` updates **store listing text & graphics only**. App binary uploads (`.aab`) remain governed by `ic80xx-release-strategy` and stay frozen (`PRODUCTION_DEPLOY_FROZEN=true`, `ENABLE_PLAY_UPLOAD=false`) unless explicitly authorized.

---

## 1. Canonical Asset Paths & Specs (`release/play_store/`)

| File | Flag | Play Asset Type | Required Spec |
|------|------|----------------|---------------|
| `release/play_store/STORE_LISTING.md` | `--text` | listing copy & ASO | Title (`1..30`), Short (`1..80`), Full (`1..4000`) |
| `release/play_store/icon_512.png` | `--icon` | `icon` | Exact `512×512` PNG, `<= 1 MB` (`80XX` chip mark) |
| `release/play_store/feature_graphic_1024x500.png` | `--feature-graphic` | `featureGraphic` | Exact `1024×500` PNG, `<= 15 MB` (`80xx IC Lab`) |
| `release/play_store/screenshots/*.png` | `--screenshots` | `phoneScreenshots` | `2–8` PNGs, sorted `01_`..`08_`, sides `320..3840px`, ratio `<= 2.0`, `<= 8 MB` |

Current ASO Title: **`80xx IC Lab: 8051 & 8085 Sim`** (`28/30` chars).

### Launcher Icon Parity Rule
When replacing `release/play_store/icon_512.png`, also update `android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`.

---

## 2. Screenshot Refresh Workflow (`CPH1823`, `1080×2340`)
```bash
# 1. Capture fresh real-device screenshots (zero ads)
npm --prefix automation run test:mobile:skip-install

# 2. Crop Android status/nav bars -> <= 2.0:1 PNGs in release/play_store/screenshots/
npm --prefix automation run export:play-screenshots

# 3. Validate text, PNG headers, dimensions, aspect ratios & caps offline
python3 scripts/upload_play_store_assets.py --dry-run --all

# 4. Commit & push to main or release/** — only changed groups upload!
git add release/play_store/
git commit -m "chore(play-store): refresh assets (#<issue-id>)"
git push origin release/ic80xx_lab_2.1.0
```

---

## 3. Manual Flags & Automatic Change Detection
- **On `push` (`main` or `release/**`):** diffs changed files under `release/play_store/` and updates **only** the modified groups in **one atomic Play Developer API edit** (`edits:commit`, discarding on any error). Runs on `ubuntu-latest` (zero load on `ic80xx-oracle-runner`).
- **On `workflow_dispatch`:** pick `target` (`auto`, `text`, `screenshots`, `icon`, `feature-graphic`, `all`), `locale` (`auto` or `en-US`), and `dry_run`.
- **CLI flags:** `--all`, `--text`, `--icon`, `--feature-graphic`, `--screenshots`, `--changed-files ...`, `--locale auto|en-US`, `--sa-file <path>`, `--dry-run`.
- **Play Console UI-only forms:** confirm **Ads**, **Data safety**, and **Store settings → Tags** manually whenever SDKs or data handling change.

---

## 5. Full GitHub Actions Play Store Workflows
| Workflow | Trigger | Purpose |
|----------|---------|---------|
| `.github/workflows/play-store-assets.yml` | `push` to `main`/`release/**` (`release/play_store/**`) or `workflow_dispatch` (`target`: `auto\|text\|screenshots\|icon\|feature-graphic\|all`) | Atomic single-edit sync of ASO Title/Short/Full description, `contactWebsite`, `icon_512.png`, `feature_graphic_1024x500.png`, and `screenshots/*.png` (only modified groups upload on push) |
| `.github/workflows/play-status.yml` | `workflow_dispatch` | Read-only live Play Console track, `versionCode`, and listing image audit |
| `.github/workflows/release-build.yml` | `workflow_dispatch` or `a*`/`b*` tags | Signed `.aab` build on `ic80xx-oracle-runner` (2 GB Gradle JVM cap), SHA-256 + 16 KB ELF gate, GitHub Release, and frozen Play deploy gate |

Required GitHub **`production`** environment secret: `GCP_SERVICE_ACCOUNT_JSON` (never commit JSON keys or print secret values).
