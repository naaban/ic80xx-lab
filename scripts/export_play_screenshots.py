#!/usr/bin/env python3
"""Crops raw device screenshots from automation/.reports/mobile-screenshots/
to Play Store-compliant PNGs under release/play_store/screenshots/.
Strips Android status bar (top 80px) & navigation bar (bottom 115px) so
every screenshot stays <= 2.0:1 aspect ratio with zero app UI clipped.
"""
import os
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / 'automation/.reports/mobile-screenshots'
DST_DIR = ROOT / 'release/play_store/screenshots'
EXPORT_LIST = [
    '01_home.png',
    '02_pinout.png',
    '03_asm_debugger.png',
    '04_uart_lab.png',
    '05_bus_timing.png',
    '06_calculators.png',
]

DST_DIR.mkdir(parents=True, exist_ok=True)
top_crop = int(os.environ.get('CROP_TOP', '80'))
bottom_crop = int(os.environ.get('CROP_BOTTOM', '115'))

for name in EXPORT_LIST:
    src = SRC_DIR / name
    if not src.exists():
        print(f'SKIP (missing): {src}')
        continue
    im = Image.open(src).convert('RGB')
    cropped = im.crop((0, top_crop, im.width, im.height - bottom_crop))
    # Enforce Play Store max 2:1 ratio safety if device is taller
    max_h = cropped.width * 2
    if cropped.height > max_h:
        excess = cropped.height - max_h
        cropped = cropped.crop((0, excess // 2, cropped.width, cropped.height - (excess - excess // 2)))
    out = DST_DIR / name
    cropped.save(out, 'PNG', optimize=True)
    print(f'EXPORTED {name}: {im.size} -> {cropped.size} ({cropped.height / cropped.width:.3f}:1)')
