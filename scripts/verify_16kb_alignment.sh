#!/usr/bin/env bash
set -euo pipefail

# Verifies every 64-bit native .so (arm64-v8a, x86_64) inside an Android App
# Bundle (.aab) or APK (.apk) has ELF LOAD segment alignment >= 16 KB (0x4000),
# as required by Google Play for Android 15+ devices.

TARGET="${1:-build/app/outputs/bundle/release/app-release.aab}"

if [ ! -f "$TARGET" ]; then
  echo "ERROR: Artifact not found: $TARGET" >&2
  exit 1
fi

python3 - "$TARGET" <<'PY'
import struct, sys, zipfile

PT_LOAD = 1

def elf_load_aligns(data: bytes):
    if len(data) < 64 or data[:4] != b'\x7fELF':
        raise ValueError('Not a valid ELF binary')
    ei_class = data[4]
    endian = '<' if data[5] == 1 else '>'
    aligns = []
    if ei_class == 2:
        (e_phoff,) = struct.unpack_from(f'{endian}Q', data, 32)
        e_phentsize, e_phnum = struct.unpack_from(f'{endian}HH', data, 54)
        for i in range(e_phnum):
            off = e_phoff + i * e_phentsize
            (p_type,) = struct.unpack_from(f'{endian}I', data, off)
            if p_type == PT_LOAD:
                (p_align,) = struct.unpack_from(f'{endian}Q', data, off + 48)
                aligns.append(p_align)
    elif ei_class == 1:
        (e_phoff,) = struct.unpack_from(f'{endian}I', data, 28)
        e_phentsize, e_phnum = struct.unpack_from(f'{endian}HH', data, 42)
        for i in range(e_phnum):
            off = e_phoff + i * e_phentsize
            (p_type,) = struct.unpack_from(f'{endian}I', data, off)
            if p_type == PT_LOAD:
                (p_align,) = struct.unpack_from(f'{endian}I', data, off + 28)
                aligns.append(p_align)
    else:
        raise ValueError(f'Unsupported ELF class: {ei_class}')
    return aligns

artifact = sys.argv[1]
failed = []
total = 0

with zipfile.ZipFile(artifact) as z:
    sos = sorted(n for n in z.namelist() if n.endswith('.so'))
    total = len(sos)
    for name in sos:
        aligns = elf_load_aligns(z.read(name))
        min_align = min(aligns, default=0)
        is_64bit = ('/arm64-v8a/' in name) or ('/x86_64/' in name)
        if min_align < 0x4000 and is_64bit:
            print(f'FAIL ({hex(min_align)} < 0x4000) | {name} | aligns={[hex(a) for a in aligns]}')
            failed.append(name)
        elif min_align < 0x4000:
            print(f'INFO (32-bit {hex(min_align)}) | {name}')
        else:
            print(f'OK   ({hex(min_align)})           | {name}')

print(f'\nChecked {total} native libraries in {artifact}. 64-bit failures: {len(failed)}')
if failed:
    sys.exit(1)
PY
