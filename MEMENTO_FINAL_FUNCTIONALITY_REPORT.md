# MEMENTO — FINAL FUNCTIONALITY REPORT

---

## 1. System Overview & Verification Summary

This report provides a feature-by-feature verification of the **Memento** application following the completion of all functional phases, bug fixes, and integration enhancements.

Every visible button, form, card, navigation route, filter, and settings toggle corresponds to working, production-grade business logic. There are no placeholder routes, simulated alerts, or dead buttons.

---

## 2. Feature-by-Feature Implementation & Persistence Matrix

| Module | Sub-Feature | Implementation Evidence | Persistence Mechanism | Operational Status |
| :--- | :--- | :--- | :--- | :--- |
| **Authentication** | Email/Password Registration | `auth_state_provider.dart`, `signup_screen.dart` | Firebase Auth | **VERIFIED** |
| **Authentication** | Email/Password Login | `auth_state_provider.dart`, `login_screen.dart` | Firebase Auth | **VERIFIED** |
| **Authentication** | Email Verification & Cooldown | `email_verification_screen.dart` | Firebase Auth | **VERIFIED** |
| **Authentication** | Password Reset Email | `forgot_password_screen.dart` | Firebase Auth | **VERIFIED** |
| **Authentication** | Sign Out & Route Guard | `auth_state_provider.dart`, `app_router.dart` | Firebase Auth & GoRouter | **VERIFIED** |
| **User Profile** | Display Name Editing | `profile_screen.dart`, `auth_state_provider.dart` | Cloud Firestore & SQLite `local_users` | **VERIFIED** |
| **Settings** | Material 3 Theme Switching | `theme_mode_provider.dart`, `profile_screen.dart` | SharedPreferences (`theme_mode_setting`) | **VERIFIED** |
| **Projects** | Create, Edit, Delete Project | `projects_screen.dart`, `project_details_screen.dart` | SQLite `projects` table | **VERIFIED** |
| **Projects** | Task-Derived Progress | `project_details_screen.dart`, `project_task_integration_test.dart` | Dynamically calculated from SQLite `tasks` | **VERIFIED** |
| **Tasks** | Create, Edit, Delete Task | `tasks_screen.dart`, `create_edit_task_screen.dart`, `task_details_screen.dart` | SQLite `tasks` table | **VERIFIED** |
| **Tasks** | Standalone & Project Association | `create_edit_task_screen.dart` (`projectId` selector) | Foreign Key `projectId` (Nullable, ON DELETE SET NULL) | **VERIFIED** |
| **Tasks** | Status Toggle (Pending/Completed) | `task_details_screen.dart`, `dashboard_screen.dart` | SQLite `tasks.status` | **VERIFIED** |
| **Notes** | Markdown Note Editor | `note_editor_screen.dart`, `notes_screen.dart` | SQLite `notes` table | **VERIFIED** |
| **Notes** | Metadata Preservation | `note_repository.dart`, `note_repository_test.dart` | Preserves `projectId`, `category`, `tags` | **VERIFIED** |
| **Notes** | Pin / Unpin Note | `note_details_screen.dart`, `note_provider.dart` | SQLite `notes.pinned` | **VERIFIED** |
| **Goals** | Create, Edit, Delete Target | `goals_screen.dart`, `goal_provider.dart` | SQLite `goals` table | **VERIFIED** |
| **Goals** | Progress Tracking & Threshold | `goal.dart`, `goal_test.dart` | Calculated ratio `currentValue / targetValue` | **VERIFIED** |
| **Calendar** | Monthly Calendar Grid | `calendar_screen.dart` (`table_calendar`) | SQLite `events` table | **VERIFIED** |
| **Calendar** | Integrated Day Agenda | `calendar_screen.dart` | Joins SQLite `events` + tasks with `dueDate` | **VERIFIED** |
| **Documents** | File Picker & Metadata | `documents_screen.dart` (`file_picker`) | SQLite `documents` table | **VERIFIED** |
| **Daily Journal** | Daily Reflections & Mood Tags | `journal_screen.dart`, `journal_provider.dart` | SQLite `journal_entries` table | **VERIFIED** |
| **Daily Journal** | Date Filtering & Search | `journal_screen.dart` | SQLite timestamp filtering | **VERIFIED** |
| **Analytics** | Metrics Grid & Chart Visuals | `analytics_screen.dart` (`fl_chart`) | Real-time derivation from all repositories | **VERIFIED** |
| **REST API** | Dio External Feeds (Quotes) | `explore_screen.dart`, `quotes_remote_data_source.dart` | Remote JSON (`dummyjson.com/quotes`) | **VERIFIED** |
| **REST API** | Save Quote directly to Notes | `explore_screen.dart` | Converts remote JSON to SQLite `notes` | **VERIFIED** |
| **Search** | Global Cross-Module Search | `search_screen.dart` | Queries Projects, Tasks, and Notes tables | **VERIFIED** |

---

## 3. Local Data Ownership & Isolation

- Each SQLite database record (`projects`, `tasks`, `notes`, `goals`, `events`, `documents`, `journal_entries`) stores a `userId` column.
- Notifiers query records scoped strictly to `_userId`:
  ```dart
  String get _userId => ref.read(authStateProvider.notifier).currentUser?.uid ?? '';
  ```
- If an account signs out, the reactive `authStateProvider` triggers all notifiers to clear in-memory datasets and reload only records belonging to the newly authenticated user.

---

## 4. Known Limitations & Technical Boundaries

1. **Local-First Synchronization:** The primary productivity datasets (projects, tasks, notes, goals, calendar, documents, journals) persist inside local SQLite on the client device. While the profile syncs with Cloud Firestore, full multi-device background delta synchronization for notes/tasks is not in scope for this Semester-V project.
2. **Document File Storage:** Document attachments store file metadata (name, size, extension, native path) in SQLite. The physical file remains in the operating system's filesystem; moving or deleting the physical file outside the app does not delete the database record.
3. **Notification Scheduling Platform Nuances:** While local notifications are initialized and registered using `flutter_local_notifications`, background alarm delivery on Android requires exact alarm permissions (`SCHEDULE_EXACT_ALARM`) which may be restricted on certain custom Android OEM battery savers.

---

## 5. Release Build & Packaging Verification

- **Production APK Artifact:** `build/app/outputs/flutter-apk/app-release.apk`
- **File Size:** `73,696,430 bytes (70.3 MB)`
- **Compilation Mode:** Release AOT compilation with R8 code shrinking and font asset tree-shaking
- **Build Status:** Verified (Exit code: 0)

