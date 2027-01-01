---
name: ic80xx-play-store-assets
description: Repo-as-source-of-truth workflow for 80xx IC Lab Google Play Store icon, feature graphic, phone screenshots, and ASO listing metadata uploaded automatically via GitHub Actions.
---

# Play Store Assets & Automated Upload Guide

All Google Play Store listing assets for **`com.nortons.a8051microcontroller`** (**`80xx IC Lab`**) live exclusively in **`release/play_store/`** and upload automatically via `.github/workflows/play-store-assets.yml` (backed by `scripts/upload_play_store_assets.py`).

**Rule:** Never upload one-off local icon, feature graphic, or screenshot files directly to Play Console — always commit them under `release/play_store/` first so git stays the single source of truth.

---

## 1. Canonical Asset Paths & Specs (`release/play_store/`)

| File | Play Asset Type | Required Spec |
|------|----------------|---------------|
| `release/play_store/icon_512.png` | `icon` | Exact `512×512` PNG, `<= 1 MB` (`80XX` chip mark) |
| `release/play_store/feature_graphic_1024x500.png` | `featureGraphic` | Exact `1024×500` PNG, `<= 15 MB` (`80xx IC Lab`) |
| `release/play_store/screenshots/*.png` | `phoneScreenshots` | `2–8` PNGs, sorted `01_`..`08_`, each side `320–3840px`, aspect ratio `<= 2.0`, `<= 8 MB` |
| `release/play_store/STORE_LISTING.md` | Listing copy & ASO | Title (`<= 30`), Short (`<= 80`), Full (`<= 4000`) |

### Launcher Icon Parity Rule
Keep the Android launcher icon synced **1:1** with `release/play_store/icon_512.png`:
- `android/app/src/main/res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/ic_launcher.png`

---

## 2. Screenshot Hygiene (`CPH1823`, `1080×2340`)
- **Zero-Ads Rule:** Play Store screenshots must never contain ads, `"Test Ad"` placeholders, status-bar icons, or Android 3-button navigation bars.
- Capture fresh screenshots via `npm --prefix automation run test:mobile:skip-install` (`automation/.reports/mobile-screenshots/`).
- Crop out Android status bar & nav bar cleanly via `npm --prefix automation run export:play-screenshots` (default `CROP_TOP=80`, `CROP_BOTTOM=115` → `1080×2145`, ratio `1.986 <= 2.0`).
- Visually inspect every final PNG under `release/play_store/screenshots/` before committing.
- Keep filename ordering explicit (`01_home.png`, `02_pinout.png`, `03_asm_debugger.png`, `04_uart_lab.png`, `05_bus_timing.png`, `06_calculators.png`).

---

## 3. Validation & Automated Upload
- **Local dry-run check** (zero network calls):
  ```bash
  python3 scripts/upload_play_store_assets.py --dry-run --all
  ```
- **Automatic CI upload** (`.github/workflows/play-store-assets.yml`):
  - Triggers on `push` to `main` or `release/**` when `release/play_store/{icon_512.png,feature_graphic_1024x500.png,screenshots/*.png}` changes.
  - Detects changed asset groups and replaces **only** those groups in **one atomic Play Developer API edit** (`edits:commit`, discarding the edit on any failure).
  - Uses `environment: production` secret `GCP_SERVICE_ACCOUNT_JSON`.
  - Runs on `ubuntu-latest` (zero impact on `ic80xx-oracle-runner`).
- **Manual trigger:** Run `Upload Play Store Assets` via `workflow_dispatch` selecting `target` (`screenshots`, `icon`, `feature-graphic`, or `all`), `locale` (default `en-US`), and `dry_run`.
- **Listing text + graphics combined sync:** `.github/workflows/play-listing.yml` (`scripts/sync_play_store_assets.mjs`) keeps `STORE_LISTING.md` (ASO title, short & full description) synced as well.

---

## 4. Play Console Policy Reminders (Manual UI Only)
Google Play Developer API v3 does **not** expose endpoints for these App Content forms — confirm them in Play Console UI whenever SDKs or data practices change:
- **App content → Ads** (`No, my app does not contain ads` while AdMob stays disabled)
- **App content → Data safety** (offline-first local storage only)
- **Store settings → Tags** (education / engineering / electronics tags for search ranking)
