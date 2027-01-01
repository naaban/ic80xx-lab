---
name: ic80xx-issue-workflow
description: Issue creation, task-list syncing, branch/commit conventions, PR multi-angle review gates, and auto-close automation for 80xx IC Lab.
---

# Issue Creator, Fixer & PR Workflow Guide

Every feature, bug fix, refactor, or release task follows an issue-linked lifecycle backed by Husky hooks (`.husky/`), task-list sync (`scripts/sync_issues_from_task_list.sh`), and GitHub PR automation (`.github/workflows/pr-issue-automation.yml`).

## 1. Issue Creation & Syncing
- **Issue Templates** (`.github/ISSUE_TEMPLATE/`):
  - `bug.yml` (`[bug: ]`, label `type:bug`) — module, repro steps, expected vs actual, priority.
  - `feature.yml` (`[feat: ]`, labels `type:feature`, `priority:P1`) — module, branch, target (active release branch `release/ic80xx_lab_<version>`, currently `release/ic80xx_lab_2.0.1`, or `develop`), acceptance criteria, test requirements.
  - `release.yml` (`[release: ]`, labels `type:release`, `priority:P0`) — cut a **new** `release/ic80xx_lab_<version>` branch whenever the semantic version changes; specify tag (`aN`/`bN`/`rN`), Play track, `version_code`, release notes.
- **Batch Sync from `projects/TASK_LIST.md`**:
  ```bash
  ./scripts/sync_issues_from_task_list.sh --dry-run --file projects/TASK_LIST.md
  ./scripts/sync_issues_from_task_list.sh --repo naaban/ic80xx-lab --file projects/TASK_LIST.md
  ./scripts/test_sync_issues_from_task_list.sh
  ```

## 2. Branch & Commit Conventions (Enforced by `.husky/`)
- Core exempt branches: `main`, `develop`, `release/*`.
- Topic branch pattern: `<type>/<issue-id>-<slug>` (`feat`, `fix`, `chore`, `docs`, `test`, `refactor`, `perf`, `ci`, `build`, `style`, `hotfix`).
- Commit message must contain `#<number>` (exempt: `Merge `, `Revert `, `fixup! `, `squash! `).

## 3. Issue Fixer Loop
1. Reproduce/clarify (failing unit/widget test first for bugs).
2. Branch `<type>/<issue-id>-<slug>` from the active release branch (`release/ic80xx_lab_<version>`) or `develop`.
3. Implement minimal fix respecting `ic80xx-config-router`, `ic80xx-ui`, and `ic80xx-mobile`.
4. Co-evolve tests (`test/automation/`, `automation/mobile/specs/*.mjs`) and affected `.agents/skills/*/SKILL.md` in the same PR.
5. Verify with `flutter analyze` and `flutter test --reporter=compact`.
6. Open PR targeting the active release branch (`release/ic80xx_lab_<version>`) or `develop`, referencing `(#<number>)` in title and `Closes #<number>` in body.

## 4. Mandatory 4-Angle PR Review Gate
1. **Regression Review** — existing modes, saved snapshots, config/router compatibility, instruction/formula accuracy.
2. **Testing Review** — unit, UI Kit (Light + Dark), `360px` overflow, and widget E2E tests added and green.
3. **Coding & Design Review** — `lib/ui_kit/` decoupling, `AppColors.adaptForDark`, `AppTypography.tabular`, typed JSON config, minimal scope.
4. **Breakage / Security Review** — no `8051.jks` passwords or `key.properties` committed; input bounds & VM step watchdog safe; Play policies respected.

## 5. Auto-Close on Merge
`.github/workflows/pr-issue-automation.yml` listens for merged PRs into `main`, `develop`, or `release/**`, posts the PR link & merge SHA, and closes referenced `#N` issues.
