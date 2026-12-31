## Summary
- Closes #<issue-number>
- Short description of changes and why.

## Changes
-

## Mandatory 4-Angle Review Gate
- [ ] **Regression Review:** Existing simulation modes, saved snapshots, config/router paths, and MCS-51 datasheet accuracy preserved.
- [ ] **Testing Review:** Unit, UI Kit (Light + Dark), `360px` overflow, and widget E2E tests updated and passing after final edit.
- [ ] **Coding & Design Review:** `lib/ui_kit/` decoupling, `AppColors.adaptForDark`, `AppTypography.tabular`, and typed JSON config respected.
- [ ] **Breakage / Security Review:** No secrets/`key.properties`/`8051.jks` committed; input bounds & VM step watchdog safe; Play policies respected.

## Verification Output
- `flutter analyze`:
- `flutter test --reporter=compact`:
- Device / build check (if applicable):
