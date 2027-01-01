# 80xx IC Lab — Test Automation

Modular on-device Android E2E automation using ADB + `uiautomator dump --compressed` (safe on Android 10 / ColorOS).

## Commands
```bash
# Syntax check all E2E spec scripts (no device required)
npm --prefix automation run check

# Full Flutter unit, UI Kit & widget automation suite
npm --prefix automation run test:flutter

# Run full Android E2E suite against already-installed debug APK
npm --prefix automation run test:mobile:skip-install

# Run a single module
npm --prefix automation run test:mobile:home
npm --prefix automation run test:mobile:learn
npm --prefix automation run test:mobile:lab
npm --prefix automation run test:mobile:settings

# Resume directly from last failed checkpoint
node automation/mobile/test-ic80xx-mobile-e2e.mjs --skip-install --resume
```

Failure screenshots and `run-state.json` checkpoints are stored under `automation/.reports/` (git-ignored).
