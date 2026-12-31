#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SYNC="$SCRIPT_DIR/sync_issues_from_task_list.sh"

TMP_MD="$(mktemp /tmp/ic80xx-tasks.XXXXXX.md)"
trap 'rm -f "$TMP_MD"' EXIT

cat > "$TMP_MD" <<'EOF'
| # | Title | Suggested Branch | Priority | Type |
|---|-------|-----------------|----------|------|
| 1 | feat: add MCS-51 VM | feat/1-mcs51-vm | P0 | feature |
| 2 | test: add UART baud tests | test/2-uart-baud | P1 | test |
EOF

OUT="$("$SYNC" --dry-run --file "$TMP_MD" --repo naaban/ic80xx-lab)"
grep -q "Parsed 2 task(s)" <<< "$OUT"
grep -q "\[DRY-RUN\] # 1: feat: add MCS-51 VM" <<< "$OUT"
grep -q "dry_run=True" <<< "$OUT"

if "$SYNC" --dry-run --file /tmp/does-not-exist-ic80xx.md >/dev/null 2>&1; then
  echo "FAIL: missing file should exit non-zero" >&2
  exit 1
fi

echo "PASS: sync_issues_from_task_list.sh self-tests succeeded."
