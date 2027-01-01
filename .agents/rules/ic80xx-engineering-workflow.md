# 80xx IC Lab Workspace Rules

1. **Config-Driven & Router-Driven Architecture (`ic80xx-config-router`)**:
   - All category/chip/feature/sub-feature visibility, metadata, layout grid counts, and any page-targeted AdMob placements MUST come from the 3-layer merged JSON config (`assets/config/all.json` + `assets/config/{development,production}.json`).
   - All screen routes MUST be registered in `assets/config/router.json` and resolved via `FeatureFlagService.instance.resolveRoute(id)` or `RouterConfigRegistry.pathFor(id)`.
   - Use unified colon-qualified identifiers `<featureId>:<subFeatureKey>` parsed with `FeatureId.parse`.
   - Use strongly-typed immutable models (`FeatureFlagConfig`, `ShellConfig`, `CategoryFlagConfig`, `ChipFlagConfig`, `ToolFeatureFlag`, `SubFeatureFlag`, `AdMobFeatureConfig`, `AdPlacementRule`, `AdPlacementType`, `RouterConfigRegistry`, `AppConfigBundle`) instead of raw ad-hoc `Map<String, dynamic>` lookups in screens.

2. **UI Kit, Contrast & Electronics Accuracy (`ic80xx-ui`, `ic80xx-mobile`)**:
   - Keep design system tokens (`AppSpacing`, `AppRadius`, `AppTypography`, `context.brand`) and reusable molecules under `lib/ui_kit/`, decoupled from `lib/core/` and Firebase.
   - Wrap tinted accent foreground icons with `AppColors.adaptForDark(color, isDark: context.brand.isDark)` so dark-mode icons always maintain high contrast (`luminance >= 0.18`).
   - Use `AppTypography.tabular` for all hex dumps, registers, pin numbers, bit strips, timing cursors, and baud error readouts.
   - Preserve pure-Dart simulation isolation and Intel MCS-51 datasheet accuracy (`CY/AC/OV/P` flags, `12/f_osc` machine cycle timing, `11.0592 MHz` vs `12 MHz` UART baud error, P0 open-drain and quasi-bidirectional sink/source warnings).

3. **Signing & Secrets Hygiene (`ic80xx-mobile`, `ic80xx-release-strategy`)**:
   - Sign Android release builds for `com.nortons.a8051microcontroller` with the existing `8051.jks` keystore (alias `nortons`) referenced via git-ignored `android/key.properties` or CI environment variables (`IC80XX_STORE_FILE`, `IC80XX_STORE_PASSWORD`, `IC80XX_KEY_ALIAS`, `IC80XX_KEY_PASSWORD`).
   - **Never** commit `storePassword`, `keyPassword`, `8051.jks`, `android/key.properties`, or service account secrets to version control, skills, rules, logs, or PR descriptions.
   - Never modify or convert `8051.jks` in-place without an explicit backup and owner confirmation.

4. **Three-Layer Testing & Quality Gate (`ic80xx-testing`)**:
   - Every architectural or feature change requires **Unit Tests (UT)** (`test/core/`, `test/features/**/domain/`), **Widget & UI Kit Tests** (`test/ui_kit/`), and **Widget E2E Automation** (`test/automation/`).
   - **Co-evolving automation rule (mandatory)**: Whenever ANY feature, instruction semantics, formula, route, copy, layout, or UX behavior changes, update the matching unit/widget tests, `test/automation/`, `automation/mobile/specs/*.mjs`, and affected `.agents/skills/*/SKILL.md` files in the **same PR**.
   - Never claim tests pass without re-running `flutter analyze` and `flutter test` after the final edit.

5. **Git Issue, Branch, PR, Multi-Angle Review & Release Discipline (`ic80xx-issue-workflow`, `ic80xx-release-strategy`, `ic80xx-play-store`)**:
   - Use `.github/ISSUE_TEMPLATE/*.yml` and `scripts/sync_issues_from_task_list.sh` to create/track issues.
   - Branch names must match `<type>/<issue-id>-<slug>` (exempt: `main`, `develop`, `release/*`); commit messages must reference `#<number>` (enforced via `.husky/`). Cut a new `release/ic80xx_lab_<version>` branch whenever the semantic version changes (currently `release/ic80xx_lab_2.0.1`), target PRs for that version at it, and keep prior shipped release branches untouched.
   - Perform and document 4 explicit reviews on every PR before merging: **Regression Review**, **Testing Review**, **Coding & Design Review**, and **Breakage/Security Review**.
   - Use `aN`/`bN`/`rN` tags on `release/ic80xx_lab_<version>` for Play tracks (`internal`, `alpha`, `production`); always pass the 16 KB ELF alignment check (`scripts/verify_16kb_alignment.sh`) and verify the `8051.jks` signer SHA-256 fingerprint.
   - Keep Google Play deployment frozen (`dry_run: true`, `play_status: draft`, `PRODUCTION_DEPLOY_FROZEN=true`, `ENABLE_PLAY_UPLOAD=false`) unless explicitly authorized by the repository owner.
   - Keep unrelated external project/application names strictly absent from code, tests, issues, PRs, and documentation.
   - If the `gstack` submodule is installed under `.agents/skills/gstack/`, apply relevant skills in degraded mode across planning, code review, QA, shipping, and release docs.
