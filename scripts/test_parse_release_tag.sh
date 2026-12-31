#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PARSER="$SCRIPT_DIR/parse_release_tag.sh"

assert_contains() {
  local out="$1"
  local expected="$2"
  local label="$3"
  if ! grep -qxF "$expected" <<< "$out"; then
    echo "FAIL [$label]: expected '$expected' in:" >&2
    echo "$out" >&2
    exit 1
  fi
}

OUT_A="$("$PARSER" a1 2.0.0)"
assert_contains "$OUT_A" "version_code=10001" "a1 version_code"
assert_contains "$OUT_A" "play_track=internal" "a1 track"
assert_contains "$OUT_A" "release_branch=release/ic80xx_lab_2.0.0" "a1 branch"

OUT_B="$("$PARSER" refs/tags/b3 2.0.0)"
assert_contains "$OUT_B" "version_code=20003" "b3 version_code"
assert_contains "$OUT_B" "play_track=alpha" "b3 track"

OUT_R="$("$PARSER" r2 2.1.0)"
assert_contains "$OUT_R" "version_code=30002" "r2 version_code"
assert_contains "$OUT_R" "play_track=production" "r2 track"
assert_contains "$OUT_R" "release_branch=release/ic80xx_lab_2.1.0" "r2 branch"

if "$PARSER" x1 >/dev/null 2>&1; then
  echo "FAIL: invalid channel prefix should exit non-zero" >&2
  exit 1
fi

if "$PARSER" aX >/dev/null 2>&1; then
  echo "FAIL: non-numeric suffix should exit non-zero" >&2
  exit 1
fi

echo "PASS: parse_release_tag.sh self-tests succeeded."
