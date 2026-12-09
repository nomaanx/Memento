# Memento — Complete Application Audit, System Analysis & Technical Documentation

> **Document Scope**: Single-file consolidated technical documentation & evidence-based audit of the Memento application (`D:\Development\Projects\memento`, Android package `com.memento.memento`, Firebase project `memento-2927a`).  
> **Status Legend**: `IMPLEMENTED AND VERIFIED` | `IMPLEMENTED BUT NOT VERIFIED` | `PARTIALLY IMPLEMENTED` | `NOT IMPLEMENTED` | `BROKclearEN` | `BLOCKED BY CONFIGURATION` | `PLANNED`

---

## 00. Executive Overview
**Memento** is a cross-platform (Android, Web, Desktop-capable) personal productivity application built with **Flutter 3.47.2** and **Dart 3.13.2**. It unifies task management, goal/milestone tracking, project organization, Markdown knowledge notes, daily journaling, calendar scheduling, Pomodoro-style focus sessions with a consistency grid, productivity analytics, device-local notifications, and an AI Goal Agent (`firebase_ai`).

- **Primary Database**: Local SQLite (`sqflite` `^2.3.3`, `memento.db` in `getApplicationDocumentsDirectory()`, schema version 4).
- **Authentication**: Firebase Authentication (`firebase_auth` `^6.6.1`) + Google Sign-In (`google_sign_in` `^6.2.1`).
- **State Management & Routing**: `flutter_riverpod` (`^3.4.3`) + `go_router` (`^18.0.1`) with `authRedirectGuard`.
- **Design System**: Warm Stone & Coral (`#F7F5F0` light background, `#111214` dark background, `#E85D2A` / `#F06A38` coral accent, `MementoSemanticColors` `ThemeExtension`).
- **Verification**: `flutter analyze` (**0 issues**), `flutter test` (**136 passed, 0 failed**), `flutter build apk --debug` (**PASS**), `flutter build web` (**PASS**).

---

## 01. Product Requirements & User Journey
- **Target Users**: Students, software engineers, and knowledge workers managing projects, deadlines, study routines, and deep-work sessions.
- **Core Workflows**:
  1. **Onboarding & Auth**: Splash -> Login / Signup / Forgot Password / Google Sign-In -> Dashboard.
  2. **Task Lifecycle**: Create Project -> Create Task (Title, Description, Priority `Low`/`Medium`/`High`/`Urgent`, Due Date + Due Time) -> Filter by Project/Priority -> Permanent Completion Confirmation (`Pending -> Completed` immutable).
  3. **Goals & Milestones**: Create Goal -> Add Milestones -> Track progress.
  4. **Knowledge & Journal**: Create Markdown Notes (with Workspace, Category, Tags, Pinning) and Daily Journal entries.
  5. **Focus & Analytics**: Run Focus Studio timer (Start/Pause/Resume/Complete/Cancel) -> Persist completed sessions -> View Focus Consistency Grid & Analytics charts.

---

## 02. Complete Feature Documentation & Status

| Module | Screen(s) | Key Capabilities | Status |
|---|---|---|---|
| **Authentication** | `SplashScreen`, `LoginScreen`, `SignupScreen`, `ForgotPasswordScreen`, `EmailVerificationScreen` | Email/password login & signup, password reset, route guard, logout | **IMPLEMENTED AND VERIFIED** (unit/widget tests) |
| **Google Sign-In** | `LoginScreen`, `SignupScreen` | `GoogleSignIn` -> Firebase credential exchange, cancellation & `PlatformException` mapping | **BLOCKED BY CONFIGURATION** (`ApiException: 10`: debug SHA-1 `D3:D3:EB:...` not yet added in Firebase Console) |
| **Dashboard** | `DashboardScreen` | Aggregated task, project, goal, and focus summaries from SQLite | **IMPLEMENTED AND VERIFIED** |
| **Tasks** | `TasksScreen`, `TaskDetailsScreen`, `CreateEditTaskScreen` | CRUD, Due Date + Due Time, `Low`/`Medium`/`High`/`Urgent`, centralized overdue (`TaskDueDateUtils`), permanent completion confirmation & immutability | **IMPLEMENTED AND VERIFIED** |
| **Projects** | `ProjectsScreen`, `ProjectDetailsScreen`, `CreateEditProjectScreen` | Project CRUD, status, task association | **IMPLEMENTED AND VERIFIED** |
| **Goals & Milestones** | `GoalsScreen`, `GoalDetailsScreen`, `CreateEditGoalScreen` | Goal CRUD, target dates, milestones | **IMPLEMENTED AND VERIFIED** |
| **Knowledge & Notes** | `NotesScreen`, `NoteDetailsScreen`, `NoteEditorScreen` | Markdown notes, workspace, category, tags, pinning, responsive layout | **IMPLEMENTED AND VERIFIED** |
| **Journal** | `JournalScreen`, `JournalEditorScreen` | Daily journal entries & timestamps | **IMPLEMENTED AND VERIFIED** |
| **Calendar** | `CalendarScreen` | Month/day view, task deadlines & calendar events | **IMPLEMENTED AND VERIFIED** |
| **Focus Sessions** | `FocusStudioScreen` | Timer (Start/Pause/Resume/Complete/Cancel), SQLite persistence, Consistency Grid | **IMPLEMENTED AND VERIFIED** |
| **Notifications** | `NotificationSettingsScreen`, `ReminderSchedulerService` | Local task reminders, overdue reminders (persisted dedup), completion notifications, daily summary | **IMPLEMENTED BUT NOT VERIFIED** (unit-tested; Android 15 hardware delivery pending) |
| **Analytics** | `AnalyticsScreen` | Completion rate, overdue count, focus duration charts (`fl_chart`) | **IMPLEMENTED AND VERIFIED** |
| **AI Goal Agent** | `GoalAgentScreen`, `GoalAgentService` | `firebase_ai` tool declarations, plan preview & approval before SQLite writes | **PARTIALLY IMPLEMENTED** (tool declarations tested; live Gemini quota not run in CI) |
| **Cloud Sync** | `SyncService`, `firestore.rules` | User-scoped `firestore.rules` created; full two-device outbox/conflict engine not built | **NOT IMPLEMENTED** |
| **Search & Profile** | `SearchScreen`, `ExploreScreen`, `ProfileScreen` | Cross-module search, Light/Dark/System theme persistence (`SharedPreferences`), logout | **IMPLEMENTED AND VERIFIED** |

---

## 03. Technology Stack
- **Framework & Language**: Flutter `3.47.2`, Dart `^3.13.2`
- **State Management**: `flutter_riverpod` `^3.4.3`
- **Routing**: `go_router` `^18.0.1`
- **Local Database**: `sqflite` `^2.3.3` (+ `sqflite_common_ffi` `^2.4.3` for desktop/tests)
- **Auth & Firebase**: `firebase_core` `^4.14.0`, `firebase_auth` `^6.6.1`, `google_sign_in` `^6.2.1`, `cloud_firestore` `^6.9.0` (secondary profile/token sync), `firebase_messaging` `^16.6.0`, `firebase_ai` `4.0.0`, `firebase_analytics` `^12.5.0`, `firebase_crashlytics` `^5.3.0`
- **Notifications & Time**: `flutter_local_notifications` `^22.3.0`, `timezone` `0.11.1`
- **UI & Utilities**: `fl_chart` `^1.2.0`, `table_calendar` `^3.2.1`, `flutter_markdown` `^0.7.7+1`, `shared_preferences` `^2.5.5`, `flutter_secure_storage` `^11.0.0`, `freezed_annotation` `^3.1.0`, `intl` `^0.20.3`, `uuid` `^4.6.0`, `mocktail` `^1.0.5`

---

## 04. Software Architecture & Diagrams

```mermaid
flowchart TD
    UI["Flutter UI Screens & Widgets"] --> RP["Riverpod Notifiers / Providers"]
    RP --> REPO["Repositories"]
    REPO --> SQLITE["SQLite (NativeStorageAdapter / WebStorageAdapter)"]
    REPO --> PREFS["SharedPreferences (Theme & Notification Prefs)"]
    REPO --> FBAUTH["Firebase Auth & Google Sign-In"]
    RP --> NOTIF["ReminderSchedulerService"]
    NOTIF --> LOCALNOTIF["flutter_local_notifications"]
    RP --> AI["GoalAgentService (firebase_ai)"]
    AI --> SQLITE
```

---

## 05. Database Architecture & ER Diagram
- **Database**: `memento.db` (SQLite, `version: 4`, `PRAGMA foreign_keys = ON`) in `getApplicationDocumentsDirectory()`.
- **Web**: `WebStorageAdapter` stores table JSON in `SharedPreferences` (`db_<table>`).
- **Account Isolation**: All user-owned tables include `userId TEXT NOT NULL` (Firebase Auth UID).

```mermaid
erDiagram
    USERS ||--o{ PROJECTS : owns
    USERS ||--o{ GOALS : owns
    USERS ||--o{ TASKS : owns
    USERS ||--o{ NOTES : owns
    USERS ||--o{ JOURNAL_ENTRIES : owns
    USERS ||--o{ CALENDAR_EVENTS : owns
    USERS ||--o{ FOCUS_SESSIONS : owns
    PROJECTS ||--o{ TASKS : contains
    GOALS ||--o{ MILESTONES : has
    TASKS ||--o{ FOCUS_SESSIONS : tracks
```

---

## 06. Authentication, Security & Firebase
- **Route Guard**: `GoRouter` `authRedirectGuard` redirects unauthenticated users to `/login` and unverified email users to `/email-verification`.
- **Google Sign-In**: Debug keystore SHA-1 (`D3:D3:EB:AD:09:7A:57:74:8E:48:F4:2A:8E:AA:8B:45:41:A2:5D:10`) must be added to Firebase Console (`memento-2927a` -> `com.memento.memento`) and `google-services.json` re-downloaded.
- **Firestore Rules**: `firestore.rules` enforces `request.auth != null && request.auth.uid == uid` and `ownerUid == uid`.
- **Release Signing**: `android/app/build.gradle.kts` currently uses debug signing for `release` builds; a release keystore is required before Play Store publishing.

---

## 07. Testing, Builds & Known Limitations
- `flutter analyze`: **0 issues**
- `flutter test`: **136 passed, 0 failed**
- `flutter build apk --debug`: **PASS** (`build\app\outputs\flutter-apk\app-debug.apk`)
- `flutter build web`: **PASS** (`build\web`)
- **Known Limitations**:
  1. Google Sign-In on Android is blocked until the debug SHA-1/SHA-256 is registered in Firebase Console.
  2. Two-device offline-first Firestore sync engine is not implemented (`firestore.rules` is ready).
  3. Remote FCM push for local SQLite tasks is not supported without a backend trigger.
  4. Physical Android 15 (`ZD222M5GDV`) runtime verification of notifications and Google Sign-In remains pending.

---

## 08. Technical Glossary
- **Riverpod**: Compile-safe reactive state management (`Notifier`, `AsyncNotifier`, `Provider`).
- **GoRouter**: Declarative URL/route-based navigation with redirect guards.
- **sqflite**: Flutter SQLite plugin for persistent relational storage.
- **ThemeExtension**: Flutter mechanism (`MementoSemanticColors`) for custom semantic color tokens.
- **Outbox Pattern**: Local queue pattern for reliable offline-first cloud synchronization.
