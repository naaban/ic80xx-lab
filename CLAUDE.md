# CLAUDE.md

Read and follow [AGENTS.md](AGENTS.md) and `.agents/rules/ic80xx-engineering-workflow.md`.
Load the matching skill under `.agents/skills/ic80xx-*/SKILL.md` before editing config/routing, UI Kit, simulation engines, signing/release workflows, issues/PRs, or tests.
For `gstack` and `flutter-agent-plugins` skills under `.agents/skills/`, read each skill's `SKILL.md` directly (in degraded mode for `gstack`, skipping global `~/.claude/skills/gstack/bin/*` scripts).
Never commit `8051.jks`, `android/key.properties`, or signing passwords.
