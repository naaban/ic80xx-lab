# 80xx IC Lab Agent Instructions

Follow all project rules in `.agents/rules/ic80xx-engineering-workflow.md` and load relevant project skills in `.agents/skills/` before modifying architecture, config/routing, UI, signing/release setup, issue/PR workflows, or tests:
- `ic80xx-config-router`: `.agents/skills/ic80xx-config-router/SKILL.md` (3-layer JSON config, unified feature/sub-feature IDs, chip-variant gating, `router.json` resolution)
- `ic80xx-ui`: `.agents/skills/ic80xx-ui/SKILL.md` (Flutter design system tokens, `BrandThemeExtension`, dark-mode contrast rules, `AppTypography.tabular`, DIP-40 & Logic Analyzer UI rules)
- `ic80xx-mobile`: `.agents/skills/ic80xx-mobile/SKILL.md` (Flutter mobile architecture, pure-Dart simulation isolation, `8051.jks` signing hygiene, 3-layer test conventions)
- `ic80xx-testing`: `.agents/skills/ic80xx-testing/SKILL.md` (unit, UI Kit, `360px` overflow, widget E2E, and optional ADB/UIAutomator testing)
- `ic80xx-issue-workflow`: `.agents/skills/ic80xx-issue-workflow/SKILL.md` (issue creator templates, task-list sync, branch/commit hooks, issue-fixer loop, 4-angle PR review gate, auto-close automation)
- `ic80xx-release-strategy`: `.agents/skills/ic80xx-release-strategy/SKILL.md` (`aN`/`bN`/`rN` tag-to-track release strategy, `8051.jks` signing secrets, 16 KB ELF alignment gate, Play Console deploy freeze)
- `ic80xx-play-store`: `.agents/skills/ic80xx-play-store/SKILL.md` (Play Store listing text, `icon_512.png`, `feature_graphic_1024x500.png`, screenshot export/validation, and auto-sync workflow)
- `ic80xx-play-store-assets`: `.agents/skills/ic80xx-play-store-assets/SKILL.md` (repo-as-source-of-truth changed-file image upload automator via `scripts/upload_play_store_assets.py` & `play-store-assets.yml`)
- `ui-ux-pro-max-skill`: `.agents/skills/ui-ux-pro-max-skill/README.md` (local Flutter UI/UX search via `python3 .agents/skills/ui-ux-pro-max-skill/src/ui-ux-pro-max/scripts/search.py --stack flutter`)

## Repository Context
- Android package name (`applicationId` / `namespace`): **`com.nortons.a8051microcontroller`** (app name: **`80xx IC Lab`**, Dart package: `ic80xx_lab`).
- Release signing keystore: `8051.jks` (alias `nortons`, `CN=Padmanaban TR, O=Nortons`, valid until Aug 6, 2042). **Never commit** `8051.jks`, `android/key.properties`, or signing passwords.
- Never overwrite, re-alias, or convert `8051.jks` in-place without an explicit backup and owner approval.
- Target platform is **Android only** (Phase 1: full **8051 / 8052 / AT89S51 / 8031**; Phase 2/3 config-gated: **8085A / 8086 / 8255A / 8253**).

## In-Repo Submodules
- `.agents/skills/gstack` — engineering workflow skills (`office-hours`, `spec`, `plan-eng-review`, `review`, `test-audit`, `ci-audit`, `ship`, `document-release`, etc.) in **degraded mode** (skip missing `~/.claude/skills/gstack/bin/*` scripts).
- `.agents/skills/flutter-agent-plugins` — official Flutter & Dart team agent skills (`flutter-build-responsive-layout`, `flutter-fix-layout-issues`, `flutter-add-widget-test`, `flutter-apply-architecture-best-practices`, etc.).

On a fresh clone, run:
```bash
git submodule update --init --recursive
```

## Git Hooks (Husky Setup)
- Run `npm install` once after cloning to activate Husky hooks (`.husky/`).
- Branch names must include an issue ID: `<type>/<issue-id>-<slug>` (e.g., `feat/5-mcs51-vm-engine`). Core branches `main`, `develop`, and `release/*` are exempt.
- Commit messages must include an issue ID (`#<number>`, e.g., `feat(simulator): add MCS-51 cycle-accurate VM (#5)`). `Merge`, `Revert`, `fixup!`, and `squash!` commits are exempt.
