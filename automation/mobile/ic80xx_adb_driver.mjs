/**
 * @fileoverview Lightweight ADB + UIAutomator driver for 80xx IC Lab on Android.
 * Follows Android 10 / ColorOS safety rules:
 * - Retries `uiautomator dump --compressed` on transient null root nodes.
 * - Uses scrollToTop() instead of blind single swipes.
 * - Prefers clickable/button nodes when header text collides with controls.
 * - Never calls `svc power stayon true` (crashes ColorOS WRITE_SETTINGS).
 */
import { execSync, spawnSync } from 'node:child_process';
import { existsSync, mkdirSync } from 'node:fs';
import path from 'node:path';

function decodeXmlEntities(str) {
  return (str || '')
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&quot;/g, '"')
    .replace(/&#10;/g, '\n')
    .replace(/&#39;/g, "'");
}

function parseBounds(boundsStr) {
  const m = boundsStr?.match(/\[(\d+),(\d+)\]\[(\d+),(\d+)\]/);
  if (!m) return null;
  const x1 = Number(m[1]);
  const y1 = Number(m[2]);
  const x2 = Number(m[3]);
  const y2 = Number(m[4]);
  return {
    x1,
    y1,
    x2,
    y2,
    cx: Math.round((x1 + x2) / 2),
    cy: Math.round((y1 + y2) / 2),
  };
}

export class Ic80xxAdbDriver {
  constructor({ device, packageName, screenshotDir }) {
    this.device = device || Ic80xxAdbDriver.detectDevice();
    this.packageName = packageName;
    this.activity = `${packageName}/.MainActivity`;
    this.screenshotDir = screenshotDir;
    if (this.screenshotDir) {
      mkdirSync(this.screenshotDir, { recursive: true });
    }
    this.screenSize = this.getScreenSize();
  }

  static detectDevice() {
    if (process.env.ADB_DEVICE) return process.env.ADB_DEVICE;
    const out = execSync('adb devices', { encoding: 'utf8' });
    const lines = out
      .split('\n')
      .map((l) => l.trim())
      .filter((l) => l && !l.startsWith('List of'));
    for (const line of lines) {
      const [id, status] = line.split(/\s+/);
      if (status === 'device') return id;
    }
    throw new Error('No connected ADB Android device found.');
  }

  adb(args, options = {}) {
    return execSync(`adb -s ${this.device} ${args}`, {
      encoding: 'utf8',
      timeout: 30000,
      ...options,
    });
  }

  sleep(ms) {
    execSync(`sleep ${(ms / 1000).toFixed(2)}`);
  }

  getScreenSize() {
    const out = this.adb('shell wm size');
    const m = out.match(/Physical size:\s*(\d+)x(\d+)/);
    return {
      width: m ? Number(m[1]) : 1080,
      height: m ? Number(m[2]) : 2340,
    };
  }

  getDeviceModel() {
    return this.adb('shell getprop ro.product.model').trim();
  }

  wakeAndUnlock() {
    try {
      this.adb('shell input keyevent KEYCODE_WAKEUP');
      this.adb('shell wm dismiss-keyguard');
    } catch (_) {}
  }

  installApk(apkPath) {
    if (!existsSync(apkPath)) {
      throw new Error(`APK not found: ${apkPath}`);
    }
    this.adb(`install -r "${apkPath}"`, { timeout: 180000 });
  }

  coldLaunch() {
    this.adb('logcat -c');
    try {
      this.adb(`shell am force-stop ${this.packageName}`);
    } catch (_) {}
    this.sleep(500);
    this.adb(
      `shell am start -n ${this.activity} -a android.intent.action.MAIN -c android.intent.category.LAUNCHER`,
    );
  }

  dumpUiNodes({ retries = 4 } = {}) {
    for (let attempt = 0; attempt < retries; attempt++) {
      let xml = '';
      try {
        xml = this.adb(
          'shell "rm -f /data/local/tmp/ic80xx_ui.xml && uiautomator dump --compressed /data/local/tmp/ic80xx_ui.xml >/dev/null 2>&1 && [ -f /data/local/tmp/ic80xx_ui.xml ] && cat /data/local/tmp/ic80xx_ui.xml || true"',
        );
      } catch (_) {
        if (attempt < retries - 1) {
          this.sleep(350);
          continue;
        }
        return [];
      }
      if (!xml.includes('<hierarchy')) {
        if (attempt < retries - 1) {
          this.sleep(350);
          continue;
        }
        return [];
      }
      const nodes = [];
      const nodeRegex = /<node\s+([^>]+?)\/?>/g;
      let match;
      while ((match = nodeRegex.exec(xml)) !== null) {
        const attrs = match[1];
        const attr = (name) => {
          const am = attrs.match(
            new RegExp(`(?:^|\\s)${name}=(?:"([^"]*)"|'([^']*)')`),
          );
          if (!am) return '';
          return decodeXmlEntities(am[1] ?? am[2] ?? '');
        };
        const bounds = parseBounds(attr('bounds'));
        const text = attr('text');
        const contentDesc = attr('content-desc');
        const hint = attr('hint');
        const label = [text, contentDesc, hint].filter(Boolean).join('\n');
        nodes.push({
          label,
          text,
          contentDesc,
          hint,
          className: attr('class'),
          clickable: attr('clickable') === 'true',
          bounds,
        });
      }
      if (nodes.length > 0 || attempt === retries - 1) {
        return nodes;
      }
      this.sleep(350);
    }
    return [];
  }

  findNode(matcher, nodes = null, { preferInput = false, preferClickable = false } = {}) {
    const list = nodes ?? this.dumpUiNodes();
    const predicate =
      matcher instanceof RegExp
        ? (n) => matcher.test(n.label)
        : (n) => n.label.toLowerCase().includes(String(matcher).toLowerCase());

    if (preferInput) {
      const editMatch = list.find(
        (n) => n.bounds && n.className.includes('EditText') && predicate(n),
      );
      if (editMatch) return editMatch;
    } else if (preferClickable) {
      const btnMatch = list.find(
        (n) => n.bounds && n.className.includes('Button') && predicate(n),
      );
      if (btnMatch) return btnMatch;
      const clickableMatch = list.find(
        (n) =>
          n.bounds &&
          !n.className.includes('EditText') &&
          n.clickable &&
          predicate(n),
      );
      if (clickableMatch) return clickableMatch;
    }
    return (
      list.find((n) => n.bounds && !n.className.includes('EditText') && predicate(n)) ||
      list.find((n) => n.bounds && predicate(n)) ||
      null
    );
  }

  dismissSystemDialogs() {
    try {
      const focus = this.adb('shell "dumpsys window | grep mCurrentFocus || true"');
      if (focus.includes('GrantPermissionsActivity')) {
        const nodes = this.dumpUiNodes();
        const allowBtn =
          this.findNode(/^(While using the app|Only this time|ALLOW)$/i, nodes) ||
          this.findNode(/^DENY$/i, nodes);
        if (allowBtn) {
          this.adb(`shell input tap ${allowBtn.bounds.cx} ${allowBtn.bounds.cy}`);
          this.sleep(600);
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  waitFor(matcher, { timeoutMs = 10000, pollMs = 450, preferInput = false, preferClickable = false } = {}) {
    const deadline = Date.now() + timeoutMs;
    while (Date.now() < deadline) {
      const node = this.findNode(matcher, null, { preferInput, preferClickable });
      if (node) return node;
      this.dismissSystemDialogs();
      this.sleep(pollMs);
    }
    throw new Error(`Timed out waiting for UI element matching: ${matcher}`);
  }

  exists(matcher, { timeoutMs = 800, pollMs = 300 } = {}) {
    const deadline = Date.now() + timeoutMs;
    while (Date.now() < deadline) {
      if (this.findNode(matcher)) return true;
      this.sleep(pollMs);
    }
    return false;
  }

  scrollDown({ distanceRatio = 0.45 } = {}) {
    const x = Math.round(this.screenSize.width * 0.5);
    const yStart = Math.round(this.screenSize.height * 0.72);
    const yEnd = Math.round(this.screenSize.height * (0.72 - distanceRatio));
    this.adb(`shell input swipe ${x} ${yStart} ${x} ${yEnd} 300`);
    this.sleep(600);
  }

  scrollUp({ distanceRatio = 0.45 } = {}) {
    const x = Math.round(this.screenSize.width * 0.5);
    const yStart = Math.round(this.screenSize.height * 0.30);
    const yEnd = Math.round(this.screenSize.height * (0.30 + distanceRatio));
    this.adb(`shell input swipe ${x} ${yStart} ${x} ${yEnd} 300`);
    this.sleep(600);
  }

  scrollToTop({ maxSwipes = 5 } = {}) {
    this.hideKeyboard();
    let prevSig = '';
    for (let i = 0; i < maxSwipes; i++) {
      const nodes = this.dumpUiNodes();
      const sig = nodes
        .filter((n) => n.bounds && n.label)
        .slice(0, 12)
        .map((n) => `${n.label}@${n.bounds.cy}`)
        .join('|');
      if (sig && sig === prevSig) return;
      prevSig = sig;
      this.scrollUp({ distanceRatio: 0.6 });
    }
  }

  scrollUntilFound(matcher, { maxSwipes = 6, preferInput = false, preferClickable = false } = {}) {
    this.hideKeyboard();
    for (let i = 0; i <= maxSwipes; i++) {
      const node = this.findNode(matcher, null, { preferInput, preferClickable });
      if (node && node.bounds.cy < this.screenSize.height * 0.88) {
        return node;
      }
      if (i < maxSwipes) this.scrollDown();
    }
    throw new Error(`Element not found after ${maxSwipes} scrolls: ${matcher}`);
  }

  tap(matcher, { scroll = false, offsetY = 0, preferClickable = true } = {}) {
    this.hideKeyboard();
    const node = scroll
      ? this.scrollUntilFound(matcher, { preferClickable })
      : this.waitFor(matcher, { preferClickable });
    this.adb(`shell input tap ${node.bounds.cx} ${node.bounds.cy + offsetY}`);
    this.sleep(650);
    return node;
  }

  goBack() {
    this.hideKeyboard();
    const backBtn = this.findNode(/^Back$/i);
    if (backBtn) {
      this.adb(`shell input tap ${backBtn.bounds.cx} ${backBtn.bounds.cy}`);
      this.sleep(700);
    } else {
      this.adb('shell input keyevent KEYCODE_BACK');
      this.sleep(700);
    }
    this.hideKeyboard();
  }

  hideKeyboard() {
    try {
      const im = this.adb('shell "dumpsys input_method | grep mInputShown || true"');
      if (im.includes('mInputShown=true')) {
        this.adb('shell input keyevent KEYCODE_BACK');
        this.sleep(450);
      }
    } catch (_) {}
  }

  assertVisible(matcher, { scroll = false, timeoutMs = 8000 } = {}) {
    return scroll
      ? this.scrollUntilFound(matcher)
      : this.waitFor(matcher, { timeoutMs });
  }

  screenshot(filename) {
    if (!this.screenshotDir) return null;
    const dest = path.join(this.screenshotDir, filename);
    execSync(`adb -s ${this.device} exec-out screencap -p > "${dest}"`);
    return dest;
  }

  getLogcat(grepPattern = 'FATAL EXCEPTION|AndroidRuntime:E|Unhandled Exception') {
    return this.adb(`logcat -d | grep -E "${grepPattern}" || true`);
  }
}
