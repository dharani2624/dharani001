# Implementation Plan — Urbania (Municipality Guide)

## 1. Goal & Audience
**Project title:** Municipality Guide  
**App name:** Urbania (`com.example.urbania`)  
**Goal:** Organize confusing, scattered municipal government procedures into clear step-by-step guides, interactive document checklists, fee/timeline references, office directories, and emergency/FAQ hubs—completely offline-first with no login required.  
**Target users:** Residents, homeowners/tenants, small business owners, and senior citizens navigating municipal services.

> **Note on sample data:** Seed content inside `Source-Code/assets/data/` uses structured, realistic example municipal guidance clearly marked with a disclaimer banner so it can be replaced or localized for any specific city/municipality.

## 2. Screens & Bottom Navigation
Bottom navigation (`NavigationBar`, Material 3) uses 5 tabs:
1. **Home** (`HomeScreen`) — Greeting, search trigger, "Continue Where You Left Off" progress card, upcoming reminders, category grid, popular procedures, and quick actions.
2. **Procedures** (`ProceduresScreen`) — Filterable & sortable procedure directory across all municipal departments.
3. **Saved** (`SavedScreen`) — Segmented tracker for In Progress, Bookmarked, and Completed procedures with step/document progress bars.
4. **Directory** (`DirectoryScreen`) — Municipal offices, zonal/ward desks, hours with live Open/Closed status, and one-tap call/email/copy/map actions.
5. **Reference** (`ReferenceScreen`) — Searchable FAQs, official forms index, municipal holiday calendar, and emergency helplines.

Secondary screens:
- **Onboarding** (`OnboardingScreen`) — 3-card skippable first-launch introduction.
- **Procedure Detail** (`ProcedureDetailScreen`) — Tabbed view (Steps | Documents | Fees & Time | Tips & Mistakes) with interactive checkboxes, notes, target reminder date, bookmark, share/copy summary, and reset.
- **Global Search** (`SearchScreen`) — Fast offline search across procedures, steps, documents, offices, FAQs, and emergency contacts with recent history.
- **Settings** (`SettingsScreen`) — Theme mode (System/Light/Dark), reading text scale, clear/reset data tools, replay onboarding, and data disclaimer/privacy note.

## 3. Data Model & Offline-First Persistence
- **Bundled JSON assets** (`Source-Code/assets/data/`):
  - `categories.json` — 7 municipal service categories
  - `procedures.json` — 12 complete multi-step procedures with documents, fees, timelines, portals, and common mistakes
  - `offices.json` — Municipal headquarters, zonal offices, ward centers, and service desks
  - `reference.json` — FAQs, official forms guide, holiday calendar, and emergency helplines
- **Local persistence (`SharedPreferences`)**:
  - Completed step IDs per procedure
  - Checked document IDs per procedure
  - Bookmarked & manually completed procedure IDs
  - Personal offline notes and target reminder dates per procedure
  - Recent searches, last opened procedure ID, onboarding completion flag, theme mode, and text scale factor

## 4. Theme & Folder Structure
Material 3 civic palette (`#0F5C6E` civic teal seed, light + dark themes, high contrast, adjustable text scale).

```text
Source-Code/
├── pubspec.yaml
├── analysis_options.yaml
├── assets/data/
│   ├── categories.json
│   ├── procedures.json
│   ├── offices.json
│   └── reference.json
├── lib/
│   ├── main.dart
│   ├── app.dart
│   ├── core/
│   │   ├── constants/app_constants.dart
│   │   ├── theme/app_theme.dart
│   │   └── utils/formatters.dart
│   ├── models/
│   │   ├── service_category.dart
│   │   ├── procedure.dart
│   │   ├── office.dart
│   │   ├── reference_models.dart
│   │   └── user_data.dart
│   ├── data/repositories/
│   │   ├── municipality_repository.dart
│   │   └── user_data_repository.dart
│   ├── providers/
│   │   └── urbania_controller.dart
│   ├── widgets/
│   │   └── common_widgets.dart
│   └── screens/
│       ├── onboarding_screen.dart
│       ├── shell_screen.dart
│       ├── home_screen.dart
│       ├── procedures_screen.dart
│       ├── procedure_detail_screen.dart
│       ├── search_screen.dart
│       ├── saved_screen.dart
│       ├── directory_screen.dart
│       ├── reference_screen.dart
│       └── settings_screen.dart
└── test/
    ├── models_test.dart
    ├── controller_test.dart
    └── widget_test.dart
```

## 5. Build & Milestone Mapping
| Stage | Deliverable | Screenshot Target |
|---|---|---|
| Phases 1–3 | Audit, plan, Flutter skeleton & `pubspec.yaml` | — |
| Phases 4–6 | Material 3 theme, models, offline JSON data, persistence controller | — |
| Phases 7–9 | Onboarding, 5-tab shell, Home Dashboard, Procedure Directory | `01-home-dashboard.png` |
| Phases 10–11 | Procedure Detail, step-by-step guide, document checklist, fees | `02-procedure-guide.png` |
| Phase 12 | Global offline search & recent queries | `03-search-results.png` |
| Phase 13 | Saved procedures, bookmarks & progress tracker | `04-saved-progress.png` |
| Phases 14–15 | Municipal offices directory & Reference hub | `05-directory-reference.png` |
| Phases 16–18 | Notes, reminders, Settings (dark mode & text scale), polish | `06-settings-dark-mode.png` |
| Phases 19–21 | Tests, analyze, release APK (`urbania-1.0.0.apk`), AAB (`urbania-1.0.0.aab`) | — |

## 6. Verification & Build Prerequisites
To compile `.apk` and `.aab` release artifacts on this machine:
- **Flutter SDK** (stable 3.x)
- **JDK 17** (`java`, `javac`, `keytool`) — Java Development Kit used by Gradle to build Android packages
- **Android SDK** (`platform-tools`, `build-tools`, Android platform API)
- Optional signing keystore (`.jks`) generated via `keytool` for Play Store signing

Once installed, run `.\build_release.ps1` from the repository root to verify tests/analyze and output:
- `apk/urbania-1.0.0.apk`
- `apk/urbania-1.0.0.aab`
