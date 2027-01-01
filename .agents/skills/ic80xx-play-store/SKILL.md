---
name: ic80xx-play-store
description: Automated Google Play Store listing, icon, feature graphic, and screenshot sync pipeline for 80xx IC Lab (com.nortons.a8051microcontroller).
---

# 80xx IC Lab — Play Store Listing & Screenshot Auto-Sync Guide

All Google Play Store text and graphics for **`com.nortons.a8051microcontroller`** are versioned under `release/play_store/` and uploaded automatically by `.github/workflows/play-listing.yml` whenever pushed to `main` or `release/**`.

> **Safety Boundary:** `play-listing.yml` updates **store listing text & graphics only**. App binary uploads (`.aab`) remain strictly governed by `ic80xx-release-strategy` and stay frozen (`PRODUCTION_DEPLOY_FROZEN=true`, `ENABLE_PLAY_UPLOAD=false`) unless explicitly authorized.

---

## 1. Canonical Brand & Asset Rules
- **App Name (exact, no hyphen):** `80xx IC Lab`
- **Package Name:** `com.nortons.a8051microcontroller`
- **Locale:** auto-detected from Play Console (`en-US`)
- **Required Asset Specs (enforced by `scripts/sync_play_store_assets.mjs`):**

| Asset Path | Play Type | Constraints |
|---|---|---|
| `release/play_store/STORE_LISTING.md` | listing text | `Title` 1..30 chars, `Short Description` 1..80, `Full Description` 1..4000 |
| `release/play_store/icon_512.png` | `icon` | Exact `512×512` PNG (shows `80XX` chip mark for readability at 48px) |
| `release/play_store/feature_graphic_1024x500.png` | `featureGraphic` | Exact `1024×500` PNG (shows `80xx IC Lab`) |
| `release/play_store/screenshots/*.png` | `phoneScreenshots` | Max **8** PNGs, aspect ratio **`<= 2.0:1`**, side bounds `320..3840 px` (sorted alphabetically) |

---

## 2. End-to-End Screenshot Refresh Workflow
Whenever UI screens change, refresh and ship screenshots in 4 steps:

```bash
# 1. Capture fresh real-device screenshots via on-device E2E runner
npm --prefix automation run test:mobile:skip-install

# 2. Crop out Android status/nav bars cleanly -> <= 2.0:1 PNGs in release/play_store/screenshots/
npm --prefix automation run export:play-screenshots

# 3. Validate PNG headers, dimensions, aspect ratios, max-8 cap & text limits offline
npm --prefix automation run sync:play:dry-run

# 4. Commit & push to main (or release/**) — GitHub Actions uploads automatically!
git add release/play_store/
git commit -m "chore(play-store): refresh screenshots (#<issue-id>)"
git push origin main
```

Optional overrides for `export_play_screenshots.py`:
- `CROP_TOP=<px>` (default `80`)
- `CROP_BOTTOM=<px>` (default `115`)

---

## 3. Manual Workflows & Local Debugging
- **Changed-file-only image automator (pure Python stdlib + `openssl`):**
  - Script: `scripts/upload_play_store_assets.py` (`--dry-run --all`, `--screenshots`, `--icon`, `--feature-graphic`, `--changed-files ...`, `--sa-file ~/Downloads/sa.json`)
  - Workflow: `.github/workflows/play-store-assets.yml` (detects changed PNGs under `release/play_store/` and replaces **only** changed image groups on push to `main` / `release/**`, plus manual `target` dispatch).
- **Auto-sync listing text & graphics on push:** `.github/workflows/play-listing.yml` watches:
  - `release/play_store/**`
  - `scripts/sync_play_store_assets.mjs`
  - `.github/workflows/play-listing.yml`
- **Manual dispatch:** trigger **Update Play Store Listing & Graphics** in GitHub Actions with `dry_run: true/false`, `language: auto`, `skip_text`, or `skip_images`.
- **Read-only status check:** trigger **Play Store Track Status (Read-Only)** (`.github/workflows/play-status.yml`) to inspect live tracks, release `versionCodes`, and listing image counts without modifying Play Console.
- **Required GitHub `production` Secret:** `GCP_SERVICE_ACCOUNT_JSON` (never commit the JSON file or print its contents).

---

## 4. Common Pitfalls
- **Stale duplicate screenshots:** Leaving old files alongside renamed ones triggers `Google Play allows at most 8 phoneScreenshots`. Always delete stale files before pushing and run `npm --prefix automation run sync:play:dry-run`.
- **Tall phone aspect ratios (`1080×2340` = `2.167:1`):** Rejected by Google Play (`> 2.0:1`). Always run `export:play-screenshots` instead of copying raw `adb screencap` output.
- **Launcher icon parity:** When replacing `release/play_store/icon_512.png`, also update `android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`.
