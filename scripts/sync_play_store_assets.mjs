#!/usr/bin/env node
/**
 * Syncs Google Play Store listing text & graphics (icon, feature graphic,
 * phone screenshots) for com.nortons.a8051microcontroller via the Android
 * Publisher v3 REST API using Node built-ins only (no extra dependencies).
 *
 * Flags:
 *   --dry-run            Validate local assets & preview without committing
 *   --language=<locale>  BCP-47 locale (default: auto-detect existing listing)
 *   --package=<pkg>      Android package name (default: com.nortons.a8051microcontroller)
 *   --skip-text          Upload graphics only (leave title/descriptions untouched)
 *   --skip-images        Upload text listing only
 */
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(__dirname, '..');
const STORE_DIR = path.join(ROOT, 'release/play_store');

function argVal(prefix) {
  const hit = process.argv.find((a) => a.startsWith(prefix));
  return hit ? hit.slice(prefix.length).trim() : null;
}

const dryRun = process.argv.includes('--dry-run');
const skipText = process.argv.includes('--skip-text');
const skipImages = process.argv.includes('--skip-images');
const requestedLang = argVal('--language=') || 'auto';
const pkg = argVal('--package=') || process.env.PACKAGE_NAME || 'com.nortons.a8051microcontroller';

function readPngDimensions(filePath) {
  const buf = fs.readFileSync(filePath);
  const sig = buf.subarray(0, 8);
  const expected = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  if (!sig.equals(expected)) {
    throw new Error(`Not a valid PNG file: ${filePath}`);
  }
  return {
    width: buf.readUInt32BE(16),
    height: buf.readUInt32BE(20),
    bytes: buf.length,
    buf,
  };
}

function extractBlock(md, heading, optional = false) {
  const re = new RegExp(`## ${heading}[^\\n]*\\n+\`\`\`text\\n([\\s\\S]*?)\\n\`\`\``);
  const m = md.match(re);
  if (!m) {
    if (optional) return '';
    throw new Error(`Missing \`\`\`text block under "## ${heading}" in STORE_LISTING.md`);
  }
  return m[1].trim();
}

function validateAssets() {
  const result = { text: null, icon: null, featureGraphic: null, screenshots: [] };

  const mdPath = path.join(STORE_DIR, 'STORE_LISTING.md');
  if (!skipText && fs.existsSync(mdPath)) {
    const md = fs.readFileSync(mdPath, 'utf8');
    const title = extractBlock(md, 'Title');
    const shortDescription = extractBlock(md, 'Short Description');
    const fullDescription = extractBlock(md, 'Full Description');
    if (title.length < 1 || title.length > 30) {
      throw new Error(`Title length ${title.length} outside 1..30 chars`);
    }
    if (shortDescription.length < 1 || shortDescription.length > 80) {
      throw new Error(`Short description length ${shortDescription.length} outside 1..80 chars`);
    }
    if (fullDescription.length < 1 || fullDescription.length > 4000) {
      throw new Error(`Full description length ${fullDescription.length} outside 1..4000 chars`);
    }
    result.text = { title, shortDescription, fullDescription };
  }

  if (!skipImages) {
    const iconPath = path.join(STORE_DIR, 'icon_512.png');
    if (fs.existsSync(iconPath)) {
      const info = readPngDimensions(iconPath);
      if (info.width !== 512 || info.height !== 512) {
        throw new Error(`icon_512.png must be 512x512 (got ${info.width}x${info.height})`);
      }
      result.icon = { path: iconPath, ...info };
    }

    const fgPath = path.join(STORE_DIR, 'feature_graphic_1024x500.png');
    if (fs.existsSync(fgPath)) {
      const info = readPngDimensions(fgPath);
      if (info.width !== 1024 || info.height !== 500) {
        throw new Error(`feature_graphic_1024x500.png must be 1024x500 (got ${info.width}x${info.height})`);
      }
      result.featureGraphic = { path: fgPath, ...info };
    }

    const shotDir = path.join(STORE_DIR, 'screenshots');
    if (fs.existsSync(shotDir)) {
      const files = fs
        .readdirSync(shotDir)
        .filter((f) => f.toLowerCase().endsWith('.png'))
        .sort();
      if (files.length > 8) {
        throw new Error(`Google Play allows at most 8 phoneScreenshots (found ${files.length})`);
      }
      for (const f of files) {
        const fp = path.join(shotDir, f);
        const info = readPngDimensions(fp);
        const ratio = Math.max(info.width, info.height) / Math.min(info.width, info.height);
        if (ratio > 2.0) {
          throw new Error(`Screenshot ${f} aspect ratio ${ratio.toFixed(3)}:1 exceeds Play limit 2.0:1 (${info.width}x${info.height})`);
        }
        if (Math.min(info.width, info.height) < 320 || Math.max(info.width, info.height) > 3840) {
          throw new Error(`Screenshot ${f} dimensions ${info.width}x${info.height} outside Play bounds 320..3840 px`);
        }
        result.screenshots.push({ name: f, path: fp, ...info, ratio });
      }
    }
  }
  return result;
}

const b64u = (x) =>
  Buffer.from(x).toString('base64').replace(/=/g, '').replace(/\+/g, '-').replace(/\//g, '_');

async function getAccessToken(sa) {
  const now = Math.floor(Date.now() / 1000);
  const head = b64u(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claim = b64u(
    JSON.stringify({
      iss: sa.client_email,
      scope: 'https://www.googleapis.com/auth/androidpublisher',
      aud: sa.token_uri || 'https://oauth2.googleapis.com/token',
      iat: now,
      exp: now + 3600,
    }),
  );
  const signer = crypto.createSign('RSA-SHA256');
  signer.update(`${head}.${claim}`);
  const jwt = `${head}.${claim}.${b64u(signer.sign(sa.private_key))}`;
  const res = await fetch(sa.token_uri || 'https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: jwt,
    }),
  });
  const data = await res.json();
  if (!res.ok) throw new Error(`OAuth token failed: HTTP ${res.status} ${JSON.stringify(data)}`);
  return data.access_token;
}

async function main() {
  const assets = validateAssets();
  console.log(`Validated assets for ${pkg} (dry_run=${dryRun}):`);
  if (assets.text) {
    console.log(
      `  text: title="${assets.text.title}" (${assets.text.title.length}/30), short=${assets.text.shortDescription.length}/80, full=${assets.text.fullDescription.length}/4000`,
    );
  }
  if (assets.icon) {
    console.log(`  icon: ${assets.icon.width}x${assets.icon.height} (${assets.icon.bytes} B)`);
  }
  if (assets.featureGraphic) {
    console.log(`  featureGraphic: ${assets.featureGraphic.width}x${assets.featureGraphic.height} (${assets.featureGraphic.bytes} B)`);
  }
  console.log(`  phoneScreenshots: ${assets.screenshots.length} file(s) -> ${assets.screenshots.map((s) => `${s.name}(${s.width}x${s.height})`).join(', ')}`);

  if (dryRun && !process.env.GCP_SERVICE_ACCOUNT_JSON) {
    console.log('DRY-RUN complete (local validation only; GCP_SERVICE_ACCOUNT_JSON not set).');
    return;
  }

  const rawSa = process.env.GCP_SERVICE_ACCOUNT_JSON;
  if (!rawSa) {
    throw new Error('GCP_SERVICE_ACCOUNT_JSON environment variable is required.');
  }
  const sa = JSON.parse(rawSa);
  const token = await getAccessToken(sa);
  const base = `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${pkg}`;
  const uploadBase = `https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/${pkg}`;
  const hJson = { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' };

  const editRes = await fetch(`${base}/edits`, { method: 'POST', headers: hJson, body: '{}' });
  const edit = await editRes.json();
  if (!editRes.ok) throw new Error(`Create edit failed: HTTP ${editRes.status} ${JSON.stringify(edit)}`);

  try {
    const listingsRes = await fetch(`${base}/edits/${edit.id}/listings`, { headers: hJson });
    const listings = await listingsRes.json();
    const lang =
      requestedLang !== 'auto'
        ? requestedLang
        : listings.listings?.[0]?.language || 'en-US';
    console.log(`Using Play locale: ${lang}`);

    if (dryRun) {
      for (const t of ['icon', 'featureGraphic', 'phoneScreenshots']) {
        const r = await (await fetch(`${base}/edits/${edit.id}/listings/${encodeURIComponent(lang)}/${t}`, { headers: hJson })).json();
        console.log(`  [CURRENT] ${t}: ${(r.images || []).length} image(s)`);
      }
      console.log('DRY-RUN complete (edit discarded without committing).');
      await fetch(`${base}/edits/${edit.id}`, { method: 'DELETE', headers: hJson });
      return;
    }

    if (assets.text) {
      const putRes = await fetch(`${base}/edits/${edit.id}/listings/${encodeURIComponent(lang)}`, {
        method: 'PUT',
        headers: hJson,
        body: JSON.stringify({ language: lang, ...assets.text }),
      });
      if (!putRes.ok) {
        throw new Error(`Listing text PUT failed: HTTP ${putRes.status} ${await putRes.text()}`);
      }
      console.log(`Updated listing text for ${lang}.`);
    }

    async function replaceAndUpload(imageType, entries) {
      if (!entries.length) return;
      const delRes = await fetch(
        `${base}/edits/${edit.id}/listings/${encodeURIComponent(lang)}/${imageType}`,
        { method: 'DELETE', headers: { Authorization: `Bearer ${token}` } },
      );
      if (!delRes.ok && delRes.status !== 404) {
        throw new Error(`DELETE ${imageType} failed: HTTP ${delRes.status}`);
      }
      for (const entry of entries) {
        const upRes = await fetch(
          `${uploadBase}/edits/${edit.id}/listings/${encodeURIComponent(lang)}/${imageType}?uploadType=media`,
          {
            method: 'POST',
            headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'image/png' },
            body: entry.buf,
          },
        );
        const data = await upRes.json();
        if (!upRes.ok) {
          throw new Error(`Upload ${imageType} (${path.basename(entry.path)}) failed: HTTP ${upRes.status} ${JSON.stringify(data)}`);
        }
        console.log(`  UPLOADED ${imageType}: ${path.basename(entry.path)} -> id=${data.image?.id}`);
      }
    }

    if (assets.icon) await replaceAndUpload('icon', [assets.icon]);
    if (assets.featureGraphic) await replaceAndUpload('featureGraphic', [assets.featureGraphic]);
    if (assets.screenshots.length > 0) await replaceAndUpload('phoneScreenshots', assets.screenshots);

    const commitRes = await fetch(`${base}/edits/${edit.id}:commit`, { method: 'POST', headers: hJson });
    const commitData = await commitRes.json();
    if (!commitRes.ok) {
      throw new Error(`Commit failed: HTTP ${commitRes.status} ${JSON.stringify(commitData)}`);
    }
    console.log(`COMMITTED edit: ${commitData.id}`);

    // Verify committed state in a fresh read-only edit
    const vEdit = await (await fetch(`${base}/edits`, { method: 'POST', headers: hJson, body: '{}' })).json();
    try {
      const vl = await (await fetch(`${base}/edits/${vEdit.id}/listings/${encodeURIComponent(lang)}`, { headers: hJson })).json();
      console.log(`VERIFIED title="${vl.title}"`);
      for (const t of ['icon', 'featureGraphic', 'phoneScreenshots']) {
        const r = await (await fetch(`${base}/edits/${vEdit.id}/listings/${encodeURIComponent(lang)}/${t}`, { headers: hJson })).json();
        console.log(`VERIFIED [${lang}] ${t}: ${(r.images || []).length} image(s)`);
      }
    } finally {
      await fetch(`${base}/edits/${vEdit.id}`, { method: 'DELETE', headers: hJson });
    }
  } catch (err) {
    await fetch(`${base}/edits/${edit.id}`, { method: 'DELETE', headers: hJson }).catch(() => {});
    throw err;
  }
}

main().catch((err) => {
  console.error(`ERROR: ${err?.message || err}`);
  process.exit(1);
});
