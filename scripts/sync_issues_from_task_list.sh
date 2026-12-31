#!/usr/bin/env bash
set -euo pipefail

# Sync GitHub issues from projects/TASK_LIST.md table rows idempotently.
# Usage:
#   ./scripts/sync_issues_from_task_list.sh [--dry-run] [--repo owner/repo] [--file path]

DRY_RUN=false
REPO="${GITHUB_REPOSITORY:-naaban/ic80xx-lab}"
TASK_FILE="projects/TASK_LIST.md"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)
      DRY_RUN=true
      shift
      ;;
    --repo)
      REPO="$2"
      shift 2
      ;;
    --repo=*)
      REPO="${1#*=}"
      shift
      ;;
    --file)
      TASK_FILE="$2"
      shift 2
      ;;
    --file=*)
      TASK_FILE="${1#*=}"
      shift
      ;;
    -h|--help)
      echo "Usage: $0 [--dry-run] [--repo owner/repo] [--file projects/TASK_LIST.md]"
      exit 0
      ;;
    *)
      echo "Error: Unknown argument: $1" >&2
      exit 1
      ;;
  esac
done

if [[ ! -f "$TASK_FILE" ]]; then
  echo "Error: Task list file not found: $TASK_FILE" >&2
  exit 1
fi

if [[ "$DRY_RUN" != "true" && -z "$REPO" ]]; then
  echo "Error: --repo <owner/repo> or GITHUB_REPOSITORY is required when not using --dry-run" >&2
  exit 1
fi

export TASK_FILE REPO DRY_RUN

python3 - <<'PY'
import json
import os
import re
import subprocess
import sys

task_file = os.environ["TASK_FILE"]
repo = os.environ["REPO"] or "<owner/repo>"
dry_run = os.environ["DRY_RUN"] == "true"

row_re = re.compile(
    r"^\|\s*(\d+)\s*\|\s*([^|]+?)\s*\|\s*([^|]+?)\s*\|\s*(P\d+)\s*\|\s*([^|]+?)\s*\|$"
)

tasks = []
with open(task_file, "r", encoding="utf-8") as fh:
    for raw_line in fh:
        line = raw_line.strip()
        m = row_re.match(line)
        if not m:
            continue
        num, title, branch, priority, issue_type = m.groups()
        tasks.append({
            "num": int(num),
            "title": title.strip(),
            "branch": branch.strip(),
            "priority": priority.strip(),
            "type": issue_type.strip(),
        })

if not tasks:
    print(f"No issue rows parsed from {task_file}", file=sys.stderr)
    sys.exit(1)

existing_titles = set()
if not dry_run:
    out = subprocess.check_output(
        [
            "gh", "issue", "list",
            "--repo", repo,
            "--state", "all",
            "--limit", "200",
            "--json", "title",
        ],
        text=True,
    )
    for item in json.loads(out):
        existing_titles.add(item["title"].strip())

print(f"Parsed {len(tasks)} task(s) from {task_file} (repo={repo}, dry_run={dry_run})")

created = 0
skipped = 0
for t in tasks:
    title = t["title"]
    branch = t["branch"]
    labels = [f"priority:{t['priority']}", f"type:{t['type']}"]
    body_lines = [
        f"Tracked from `{task_file}` item #{t['num']}.",
        "",
        f"- **Priority:** `{t['priority']}`",
        f"- **Type:** `{t['type']}`",
    ]
    if branch and branch not in ("—", "-"):
        body_lines.append(f"- **Suggested Branch:** `{branch}`")
    body = "\n".join(body_lines)

    if dry_run:
        print(f"[DRY-RUN] #{t['num']:>2}: {title} | labels={','.join(labels)} | branch={branch}")
        continue

    if title in existing_titles:
        print(f"[SKIP] Exists: {title}")
        skipped += 1
        continue

    cmd = [
        "gh", "issue", "create",
        "--repo", repo,
        "--title", title,
        "--body", body,
    ]
    for lbl in labels:
        cmd.extend(["--label", lbl])
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        fallback_cmd = [
            "gh", "issue", "create",
            "--repo", repo,
            "--title", title,
            "--body", body,
        ]
        subprocess.check_call(fallback_cmd)
    else:
        print(res.stdout.strip())
    created += 1

print(f"Summary: total={len(tasks)}, created={created}, skipped={skipped}, dry_run={dry_run}")
PY
