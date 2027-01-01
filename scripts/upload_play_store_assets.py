#!/usr/bin/env python3
"""Upload Google Play Store graphics (icon, feature graphic, phone screenshots).

Uses only the Python standard library plus ``openssl`` for RS256 JWT signing so
it runs cleanly on both GitHub-hosted and self-hosted runners without pip setup.

Examples:
  # Validate all local assets without calling Google Play API:
  python3 scripts/upload_play_store_assets.py --dry-run --all

  # Upload only asset types corresponding to git-changed paths:
  python3 scripts/upload_play_store_assets.py --changed-files release/play_store/screenshots/01_home.png

  # Upload everything using a local service account JSON file:
  python3 scripts/upload_play_store_assets.py --all --sa-file ~/Downloads/sa.json
"""
from __future__ import annotations

import argparse
import base64
import json
import os
import struct
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STORE_DIR = ROOT / "release" / "play_store"
ICON_PATH = STORE_DIR / "icon_512.png"
FEATURE_GRAPHIC_PATH = STORE_DIR / "feature_graphic_1024x500.png"
SCREENSHOTS_DIR = STORE_DIR / "screenshots"
DEFAULT_PACKAGE = "com.nortons.a8051microcontroller"


def read_png_size(path: Path) -> tuple[int, int]:
    """Read (width, height) from a PNG file's IHDR header."""
    with path.open("rb") as f:
        header = f.read(24)
    if len(header) < 24 or header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
        raise ValueError(f"{path} is not a valid PNG file")
    width, height = struct.unpack(">II", header[16:24])
    return width, height


def validate_icon(path: Path) -> tuple[int, int]:
    if not path.is_file():
        raise FileNotFoundError(f"Missing store icon: {path}")
    w, h = read_png_size(path)
    if (w, h) != (512, 512):
        raise ValueError(f"Store icon must be 512x512, got {w}x{h}: {path}")
    if path.stat().st_size > 1024 * 1024:
        raise ValueError(f"Store icon exceeds 1 MB limit: {path}")
    return w, h


def validate_feature_graphic(path: Path) -> tuple[int, int]:
    if not path.is_file():
        raise FileNotFoundError(f"Missing feature graphic: {path}")
    w, h = read_png_size(path)
    if (w, h) != (1024, 500):
        raise ValueError(f"Feature graphic must be 1024x500, got {w}x{h}: {path}")
    if path.stat().st_size > 15 * 1024 * 1024:
        raise ValueError(f"Feature graphic exceeds 15 MB limit: {path}")
    return w, h


def validate_screenshots(paths: list[Path]) -> list[tuple[Path, int, int]]:
    if not paths:
        raise FileNotFoundError(f"No PNG screenshots found in {SCREENSHOTS_DIR}")
    if len(paths) < 2 or len(paths) > 8:
        raise ValueError(f"Google Play requires 2-8 phone screenshots, found {len(paths)}")
    results: list[tuple[Path, int, int]] = []
    for p in paths:
        w, h = read_png_size(p)
        short_side, long_side = min(w, h), max(w, h)
        if short_side < 320 or long_side > 3840:
            raise ValueError(f"Screenshot {p.name} dimensions {w}x{h} outside 320..3840px")
        ratio = long_side / short_side
        if ratio > 2.0:
            raise ValueError(f"Screenshot {p.name} aspect ratio {ratio:.3f} exceeds 2.0 limit ({w}x{h})")
        if p.stat().st_size > 8 * 1024 * 1024:
            raise ValueError(f"Screenshot {p.name} exceeds 8 MB limit")
        results.append((p, w, h))
    return results


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode("ascii")


def fetch_access_token(sa: dict) -> str:
    now = int(time.time())
    header = b64url(json.dumps({"alg": "RS256", "typ": "JWT"}).encode("utf-8"))
    claims = b64url(
        json.dumps(
            {
                "iss": sa["client_email"],
                "scope": "https://www.googleapis.com/auth/androidpublisher",
                "aud": sa["token_uri"],
                "iat": now,
                "exp": now + 3600,
            }
        ).encode("utf-8")
    )
    unsigned = f"{header}.{claims}".encode("ascii")

    with tempfile.NamedTemporaryFile("w", delete=False) as kf:
        kf.write(sa["private_key"])
        key_path = kf.name
    try:
        sig = subprocess.check_output(
            ["openssl", "dgst", "-sha256", "-sign", key_path],
            input=unsigned,
        )
    finally:
        os.unlink(key_path)

    assertion = f"{header}.{claims}.{b64url(sig)}"
    body = urllib.parse.urlencode(
        {
            "grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
            "assertion": assertion,
        }
    ).encode("ascii")
    req = urllib.request.Request(sa["token_uri"], data=body)
    with urllib.request.urlopen(req, timeout=30) as resp:
        return json.loads(resp.read().decode("utf-8"))["access_token"]


def api_json(url: str, token: str, method: str = "GET", payload: dict | None = None) -> dict:
    headers = {"Authorization": f"Bearer {token}"}
    data = None
    if payload is not None:
        headers["Content-Type"] = "application/json"
        data = json.dumps(payload).encode("utf-8")
    elif method in ("POST", "PUT"):
        data = b""
    req = urllib.request.Request(url, data=data, headers=headers, method=method)
    with urllib.request.urlopen(req, timeout=60) as resp:
        raw = resp.read().decode("utf-8")
        return json.loads(raw) if raw else {}


def upload_png(url: str, token: str, path: Path) -> dict:
    req = urllib.request.Request(
        url,
        data=path.read_bytes(),
        headers={
            "Authorization": f"Bearer {token}",
            "Content-Type": "image/png",
        },
        method="POST",
    )
    with urllib.request.urlopen(req, timeout=90) as resp:
        return json.loads(resp.read().decode("utf-8"))


def main() -> int:
    parser = argparse.ArgumentParser(description="Upload Play Store graphic assets.")
    parser.add_argument(
        "--package",
        default=os.environ.get("ANDROID_PACKAGE_NAME", DEFAULT_PACKAGE),
        help=f"Android applicationId (default: {DEFAULT_PACKAGE})",
    )
    parser.add_argument("--locale", default="en-US", help="Play listing locale (default: en-US)")
    parser.add_argument("--sa-file", help="Path to GCP service account JSON file")
    parser.add_argument("--all", action="store_true", help="Upload icon, feature graphic, and screenshots")
    parser.add_argument("--icon", action="store_true", help="Upload icon_512.png")
    parser.add_argument("--feature-graphic", action="store_true", help="Upload feature_graphic_1024x500.png")
    parser.add_argument("--screenshots", action="store_true", help="Replace phoneScreenshots with screenshots/*.png")
    parser.add_argument(
        "--changed-files",
        nargs="*",
        default=None,
        help="Git-changed repo-relative paths used to decide which asset groups to upload",
    )
    parser.add_argument("--dry-run", action="store_true", help="Validate assets without calling Play API")
    args = parser.parse_args()

    upload_icon = args.all or args.icon
    upload_feature = args.all or args.feature_graphic
    upload_shots = args.all or args.screenshots

    if args.changed_files is not None:
        normalized = [p.replace("\\", "/").lstrip("./") for p in args.changed_files]
        if "release/play_store/icon_512.png" in normalized:
            upload_icon = True
        if "release/play_store/feature_graphic_1024x500.png" in normalized:
            upload_feature = True
        if any(p.startswith("release/play_store/screenshots/") and p.endswith(".png") for p in normalized):
            upload_shots = True

    if not (upload_icon or upload_feature or upload_shots):
        print("No Play Store image assets changed; nothing to upload.")
        return 0

    shot_files = sorted(SCREENSHOTS_DIR.glob("*.png")) if upload_shots else []
    if upload_icon:
        w, h = validate_icon(ICON_PATH)
        print(f"Validated icon: {ICON_PATH.relative_to(ROOT)} ({w}x{h})")
    if upload_feature:
        w, h = validate_feature_graphic(FEATURE_GRAPHIC_PATH)
        print(f"Validated feature graphic: {FEATURE_GRAPHIC_PATH.relative_to(ROOT)} ({w}x{h})")
    if upload_shots:
        for p, w, h in validate_screenshots(shot_files):
            print(f"Validated screenshot: {p.relative_to(ROOT)} ({w}x{h}, ratio={max(w, h)/min(w, h):.3f})")

    if args.dry_run:
        print("DRY RUN: validation passed; skipped Play Developer API upload.")
        return 0

    sa_raw = ""
    if args.sa_file:
        sa_raw = Path(args.sa_file).expanduser().read_text(encoding="utf-8")
    else:
        sa_raw = os.environ.get("GCP_SERVICE_ACCOUNT_JSON", "")
    if not sa_raw.strip():
        print("ERROR: Provide --sa-file or GCP_SERVICE_ACCOUNT_JSON env var.", file=sys.stderr)
        return 2

    sa = json.loads(sa_raw)
    token = fetch_access_token(sa)
    base = f"https://androidpublisher.googleapis.com/androidpublisher/v3/applications/{args.package}"
    up_base = f"https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/{args.package}"

    edit = api_json(f"{base}/edits", token, method="POST", payload={})
    edit_id = edit["id"]
    print(f"Opened Play edit: {edit_id} (package={args.package}, locale={args.locale})")

    try:
        def replace_image_type(image_type: str, files: list[Path]) -> None:
            try:
                api_json(f"{base}/edits/{edit_id}/listings/{args.locale}/{image_type}", token, method="DELETE")
            except urllib.error.HTTPError as e:
                if e.code != 404:
                    raise
            for fp in files:
                res = upload_png(
                    f"{up_base}/edits/{edit_id}/listings/{args.locale}/{image_type}?uploadType=media",
                    token,
                    fp,
                )
                img_id = res.get("image", {}).get("id", "?")
                print(f"  Uploaded {image_type}: {fp.name} (id={img_id})")

        if upload_icon:
            replace_image_type("icon", [ICON_PATH])
        if upload_feature:
            replace_image_type("featureGraphic", [FEATURE_GRAPHIC_PATH])
        if upload_shots:
            replace_image_type("phoneScreenshots", shot_files)

        committed = api_json(f"{base}/edits/{edit_id}:commit", token, method="POST")
        print(f"Committed Play edit: {committed.get('id', edit_id)}")
        return 0
    except Exception:
        try:
            api_json(f"{base}/edits/{edit_id}", token, method="DELETE")
            print(f"Discarded failed edit: {edit_id}", file=sys.stderr)
        except Exception:
            pass
        raise


if __name__ == "__main__":
    raise SystemExit(main())
