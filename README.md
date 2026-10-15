# Memento — A Digital Second Brain for Knowledge, Projects, and Productivity

**Memento** is a complete personal knowledge-management and productivity application built with Flutter, Dart, Riverpod, GoRouter, SQLite, and Firebase. It is designed to help users capture ideas, organize multi-step projects, track actionable tasks, schedule calendar events, set measurable goals, maintain daily reflections, attach reference documents, and analyze productivity trends.

---

## Key Features

- **Projects Workspace:** Create, edit, and organize projects with priority levels, deadline dates, and automatic progress calculation driven by task completion.
- **Tasks & Checklist:** Create standalone or project-associated tasks with priority flags, due dates, overdue detection, and inline completion toggling.
- **Knowledge Base (Notes):** Rich markdown notes supporting tagging, categorization, pinned status, and project linking.
- **Goals & Targets:** Set numeric targets and deadlines, track progress percentage, and mark milestones as completed.
- **Calendar & Agenda:** Interactive monthly calendar view with unified daily schedule integrating calendar events and due tasks.
- **Documents & Attachments:** Attach local documents and reference files with file picker integration and metadata inspectability.
- **Daily Journal:** Record daily reflections, thoughts, and mood tags with date filtering and full-text search.
- **Productivity Analytics:** Visual dashboard with interactive charts (fl_chart) showing task completion ratios, priority distribution, and project health.
- **Explore & REST API Demonstration:** Live external REST API feed consuming inspirational quotes via Dio with 1-tap saving directly into Memento notes.
- **Authentication & Profile:** Firebase Authentication with secure user boundaries, email verification, password reset, and dynamic Material 3 theme switching (System, Light, Dark).

---

## Technology Stack

- **Framework:** Flutter 3.x / Dart 3.x
- **UI Architecture:** Material 3 with responsive shells for Mobile, Tablet, and Desktop
- **State Management:** Riverpod 3 (`AsyncNotifier`, `Notifier`, `Provider`)
- **Routing:** GoRouter 18 with deep linking and auth redirect guards
- **Local Persistence:** SQLite (`sqflite`) with versioned migrations (v1 -> v2 -> v3) and foreign key integrity
- **Cloud Backend:** Firebase Authentication & Cloud Firestore
- **Networking:** Dio HTTP client with custom timeouts and error handling
- **Calendar & Charts:** `table_calendar` and `fl_chart`
- **Preferences:** `shared_preferences` for theme mode and app settings
- **Notifications:** `flutter_local_notifications` for task reminders

---

## Architecture Overview

Memento implements Clean Architecture organized in a Feature-First modular pattern:
```
lib/
├── core/                  # DatabaseHelper, Router, Network, Theme, Layout shells
└── features/              # Vertical slices: projects, tasks, notes, goals, calendar, documents, journal, analytics, explore, auth, profile, search
```

Each feature slice contains:
- `domain/`: Pure Dart entities and abstract repository contracts.
- `data/`: SQLite local data sources and repository implementations.
- `presentation/`: Riverpod state notifiers and responsive UI screens.

---

## Setup & Running Instructions

### 1. Prerequisites
- Flutter SDK (version 3.13.2+)
- Dart SDK (version 3.13.2+)
- Android SDK / Studio (for Android build)

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Run Static Analysis
```bash
flutter analyze
```
Expected result: **0 issues found**.

### 4. Run Automated Tests
```bash
flutter test
```
Runs the complete test suite including migration tests, integration tests, and unit tests (19/19 passing).

### 5. Run the Application
```bash
flutter run
```

### 6. Generate Android Release APK
```bash
flutter build apk --release
```
The resulting release binary will be generated at `build/app/outputs/flutter-apk/app-release.apk`.

---

## University Documentation Links

- [Comprehensive Project Report](docs/PROJECT_REPORT.md)
- [System Architecture Specification](docs/ARCHITECTURE.md)
- [Automated Testing Guide](docs/TESTING_GUIDE.md)
- [University Technical Viva Guide](docs/UNIVERSITY_VIVA_GUIDE.md)
- [Implementation Progress Summary](MEMENTO_IMPLEMENTATION_PROGRESS.md)
- [Final Functionality Report](MEMENTO_FINAL_FUNCTIONALITY_REPORT.md)
- [Final Test Report](MEMENTO_FINAL_TEST_REPORT.md)
- [Final Review Readiness Report](MEMENTO_FINAL_REVIEW_READINESS.md)
