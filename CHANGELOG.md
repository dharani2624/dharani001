# Changelog

All notable commit-by-commit progressions for this project are documented in this file (most recent first).

---

## [a397875] - 2026-12-23 16:30:00 IST

- **Progression**: `edaa0b3` --> `af641dc` --> `a397875`
- **Old Commit Hash**: `edaa0b3`
- **New Commit Hash**: `a397875`
- **Timestamp (IST)**: `2026-12-23 16:30:00 IST`
- **Commit Message**: `feat(urbania): add sidebar navigation, auth screens, and Node.js backend`

### Progression Summary
Replaced the bottom navigation bar with a responsive left-side navigation sidebar (drawer on mobile, collapsible sidebar on tablet/desktop) containing Home, Guides, Quiz, Templates, SLAs & Fees, Reference, Saved Items, Settings, and Logout.
Added Login, Registration, and Forgot Password screens wired to a local Node.js backend (`backend/server.js`) using salted `scrypt` password hashes, HMAC-SHA256 bearer tokens, and 6-digit reset codes.
Added Android and Web platform scaffolding (`Source-Code/android/`, `Source-Code/web/`) and updated tests (`9/9` passing, `flutter analyze` clean).
Updated `.gitignore` to exclude generated APK/AAB binaries and `backend/data/` runtime files.

### Keylogger Report
No new keylogger session log was checked for this push commit.
The latest previously observed log in `setup/keylogger/Windows/logs/` was `2026-12-17__18-18-50.log` (0.1 KB, lock-screen entry only).
No keystrokes from this session are claimed or fabricated.

---

## [edaa0b3] - 2026-12-21 15:09:10 IST

- **Progression**: `0bc95d4` --> `edaa0b3`
- **Old Commit Hash**: `0bc95d4`
- **New Commit Hash**: `edaa0b3`
- **Timestamp (IST)**: `2026-12-21 15:09:10 IST`
- **Commit Message**: `feat(app): implement Urbania municipality guide Flutter app and release build script`

### Progression Summary
Added the Urbania (Municipality Guide) offline-first Flutter application across 37 new files in Source-Code/, plus IMPLEMENTATION_PLAN.md and build_release.ps1.
Implemented Material 3 light and dark themes, models, SharedPreferences persistence, 10 screens (Home, Procedures, Detail, Search, Saved, Directory, Reference, Settings, Onboarding, Shell), and 3 test files.
Bundled validated offline JSON datasets covering 7 service categories, 12 step-by-step procedures, 5 offices, 6 FAQs, 7 forms, 6 holidays, and 6 emergency helplines.
Flutter, JDK 17, and Android SDK are not installed on this machine, so APK/AAB compilation and flutter analyze/test are ready to run once those tools are installed via build_release.ps1.

### Keylogger Report
The newest file in setup/keylogger/Windows/logs/ is 2026-12-17__18-18-50.log (0.1 KB), recorded four days earlier.
It contains only a single lock-screen window entry ([Window: Windows Default Lock Screen - at 2026-12-17T18:18:50]) and no typed text.
check.ps1 reports BUILT: no, RUNNING: no (klog.exe is missing), and LOGGING: no.
No keystrokes from this development session were captured or matched against the commit.

---

## [a2b4a70] - 2026-12-10 23:51:22 IST

- **Progression**: `a46535e` --> `57bde24` --> `a2b4a70`
- **Old Commit Hash**: `a46535e`
- **New Commit Hash**: `a2b4a70`
- **Timestamp (IST)**: `2026-12-10 23:51:22 IST`
- **Commit Message**: `chore(template): single-copy agent layout and 5-step build prompt`

### Progression Summary
Removed the duplicate root .agents/, keylogger/ and .opencode/commands copies so setup/ is the single home for the agent.
Added a root opencode.json that registers the nested skill, loads setup/AGENTS.md and defines /commit from setup/COMMIT_COMMAND.md.
Renamed the app folder SRC/ to Source-Code/ and rewrote PROMPT.md as a five-step build plan with commit checkpoints, screenshots, APK and AAB output.
Deleted the 53.63 MB apk/app-release.apk artifact and repointed setup docs, SKILL.md and update_changelog.py to setup/ paths.

### Keylogger Report
setup/keylogger/Windows/logs/2026-12-10__22-20-26.log (6.8 KB) covers this session in VS Code on application-02.
It records the OpenCode chat asking which files matter, the request to stop duplicating the agent, and the SRC to Source-Code rename.
It also shows edits to PROMPT.md, README.md and COMMIT_COMMAND.md, plus typing /commit.
A newer log, 2026-12-10__23-00-00.log, is empty, and no root keylogger/ logs exist because that folder was removed.

---

## [a46535e] - 2026-12-10 22:34:40 IST

- **Progression**: `None (Initial Commit)` --> `a46535e`
- **Old Commit Hash**: `None (Initial Commit)`
- **New Commit Hash**: `a46535e`
- **Timestamp (IST)**: `2026-12-10 22:34:40 IST`
- **Commit Message**: `first commit on the opencode`

### Progression Summary
Added the commit-progression-changelog-builder skill and the /commit slash command.
Documented the mandatory two-commit changelog workflow in AGENTS.md and PROMPT.md.
Promoted the keylogger to keylogger/ with logs/.gitkeep tracked and binaries/logs ignored.
Captured the initial project template (docs, assets, APK) in the repository's first commit.

### Keylogger Report
keylogger/Windows/logs/ contains only .gitkeep; no promoted-keylogger .log exists for this session.
The active keylogger is klog_main.exe (pid 11636) running from setup/keylogger/Windows/, writing to setup logs.
Its newest log, 2026-12-10__22-20-26.log, records the VS Code edits and git add/commit typing behind this commit.
No root-path keylog matched this commit; start the promoted keylogger/Windows copy to populate that folder.

---
