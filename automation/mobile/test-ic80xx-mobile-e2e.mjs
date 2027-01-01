/**
 * @fileoverview Modular, Route-Aware On-Device Android E2E Runner for 80xx IC Lab.
 *
 * Flags:
 *   --skip-install      Reuse already-installed APK
 *   --only=<module>     Run a single module (home|learn|lab|settings)
 *   --from=<module>     Resume starting from <module>
 *   --route=<routeKey>  Start from a specific routeKey (see specs/routes.mjs)
 *   --resume            Automatically resume from last failed checkpoint
 */
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Ic80xxAdbDriver } from './ic80xx_adb_driver.mjs';
import { IC80XX_ROUTES, loadRunState, saveRunState } from './specs/routes.mjs';
import * as homeSpec from './specs/01-home-shell.spec.mjs';
import * as learnSpec from './specs/02-learn.spec.mjs';
import * as labSpec from './specs/03-lab.spec.mjs';
import * as settingsSpec from './specs/04-settings.spec.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT_DIR = path.resolve(__dirname, '../..');
const SCREENSHOT_DIR = path.resolve(__dirname, '../.reports/mobile-screenshots');
const DEFAULT_APK = path.join(
  ROOT_DIR,
  'build/app/outputs/flutter-apk/app-debug.apk',
);
const PACKAGE = 'com.nortons.a8051microcontroller';

const ALL_SPECS = [homeSpec, learnSpec, labSpec, settingsSpec];

function argValue(prefix) {
  const found = process.argv.find((a) => a.startsWith(prefix));
  return found ? found.slice(prefix.length).trim() : null;
}

const skipInstall = process.argv.includes('--skip-install');
const resumeMode = process.argv.includes('--resume');
let onlyModule = argValue('--only=');
let fromModule = argValue('--from=');
let startRoute = argValue('--route=');

if (resumeMode) {
  const prev = loadRunState();
  if (!prev || prev.status !== 'failed') {
    console.log('No failed checkpoint found; running from start.');
  } else {
    fromModule = prev.failedModule;
    startRoute = prev.failedRoute;
    console.log(
      `Resuming from checkpoint: module="${fromModule}", route="${startRoute}" (${prev.failedPath})`,
    );
  }
}

if (startRoute && !fromModule && !onlyModule) {
  const entry = IC80XX_ROUTES[startRoute];
  if (!entry) {
    console.error(`Unknown routeKey "${startRoute}". Check specs/routes.mjs.`);
    process.exit(1);
  }
  onlyModule = entry.module;
}

let selectedSpecs = ALL_SPECS;
if (onlyModule) {
  selectedSpecs = ALL_SPECS.filter((s) => s.moduleName === onlyModule);
  if (selectedSpecs.length === 0) {
    console.error(
      `Unknown module "${onlyModule}". Valid: ${ALL_SPECS.map((s) => s.moduleName).join(', ')}`,
    );
    process.exit(1);
  }
} else if (fromModule) {
  const idx = ALL_SPECS.findIndex((s) => s.moduleName === fromModule);
  if (idx === -1) {
    console.error(
      `Unknown module "${fromModule}". Valid: ${ALL_SPECS.map((s) => s.moduleName).join(', ')}`,
    );
    process.exit(1);
  }
  selectedSpecs = ALL_SPECS.slice(idx);
}

const driver = new Ic80xxAdbDriver({
  packageName: PACKAGE,
  screenshotDir: SCREENSHOT_DIR,
});

async function main() {
  console.log('========================================================================');
  console.log('80xx IC Lab — Route-Aware Modular Android E2E Suite');
  console.log(
    `Device: ${driver.device} (${driver.getDeviceModel()}) | Package: ${PACKAGE}`,
  );
  console.log(
    `Modules: ${selectedSpecs.map((s) => s.moduleName).join(' -> ')}`,
  );
  console.log('========================================================================');

  driver.wakeAndUnlock();
  if (!skipInstall) {
    console.log(`[Setup] Installing APK: ${DEFAULT_APK}`);
    driver.installApk(DEFAULT_APK);
  }
  driver.coldLaunch();
  driver.waitFor(/80xx IC Lab/i, { timeoutMs: 25000 });

  const context = { startRoute: startRoute || null, started: !startRoute };
  for (const spec of selectedSpecs) {
    console.log(`\n[Module] ${spec.moduleName}`);
    await spec.run(driver, context);
  }

  const logs = driver.getLogcat('FATAL EXCEPTION|AndroidRuntime:E|Unhandled Exception');
  if (logs.trim()) {
    throw new Error(`Fatal runtime errors detected in logcat:\n${logs}`);
  }

  saveRunState({
    status: 'passed',
    modules: selectedSpecs.map((s) => s.moduleName),
    finishedAt: new Date().toISOString(),
  });
  console.log('\nPASS: All selected on-device E2E specs passed with zero fatal logcat errors.');
  console.log(`Screenshots saved under: ${SCREENSHOT_DIR}`);
}

main().catch((err) => {
  console.error(`\nFAIL: ${err?.message || err}`);
  process.exit(1);
});
