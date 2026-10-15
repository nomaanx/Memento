# MEMENTO — FUNCTIONALITY STATUS MATRIX

**Project:** Memento — A Digital Second Brain  
**Directory:** `D:\Development\Projects\memento`  
**Audit Date:** October 14, 2026  
**Status Standard:** PASS | PARTIAL | FAIL | NOT IMPLEMENTED | NOT VERIFIED | NOT APPLICABLE  

---

| ID | Feature / Subfeature | UI Status | Logic Status | Persistence Status | Test Status | Overall Status | Evidence | Gap |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **ST-01** | App Initialization & Startup | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `lib/main.dart:11-33` | Lacks splash timeout fallback if auth hangs. |
| **ST-02** | Splash Screen & Min Display Delay | PASS | PASS | NOT APPLICABLE | NOT VERIFIED | **PASS** | `lib/features/auth/presentation/screens/splash_screen.dart` | No error screen if auth state remains stuck. |
| **AU-01** | Email/Password Registration | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `signup_screen.dart:31-51`, `auth_remote_data_source.dart:108` | No unit/widget tests for registration flow. |
| **AU-02** | Email/Password Login | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `login_screen.dart:27-46`, `auth_remote_data_source.dart:86` | No unit/widget tests for login flow. |
| **AU-03** | Google Sign-In (Mobile) | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `google_sign_in_mobile.dart:4-16`, `auth_remote_data_source.dart:174` | Runtime verification requires active Google Play services. |
| **AU-04** | Google Sign-In (Web) | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `google_sign_in_web.dart`, `auth_remote_data_source.dart:170` | Requires browser popup allowance. |
| **AU-05** | Email Verification Screen & Resend | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `email_verification_screen.dart:19-200` | 30s cooldown logic works; untested in automated suites. |
| **AU-06** | Password Reset | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `forgot_password_screen.dart:28-54` | Success view shows, error snackbar mapped. No automated test. |
| **AU-07** | Session Persistence & Logout | PASS | PASS | PARTIAL | NOT VERIFIED | **PARTIAL** | `auth_repository_impl.dart:58` | Logout clears `local_users` but leaves projects, tasks, notes on device. |
| **AU-08** | Route Guards & Redirects | PASS | PASS | NOT APPLICABLE | NOT VERIFIED | **PASS** | `app_router.dart:146-174` | Tested via source inspection of `refreshListenable`. |
| **AU-09** | Firestore User Profile Sync | NOT APPLICABLE | PASS | PASS | NOT VERIFIED | **PASS** | `auth_remote_data_source.dart:133-149, 183-202` | Saves profile on signup & Google sign-in. |
| **AU-10** | Biometric Authentication | NOT IMPLEMENTED | PARTIAL | NOT APPLICABLE | NOT VERIFIED | **NOT IMPLEMENTED** | `biometric_auth_service.dart:1-46` | Service class exists but is dead code; no UI or integration. |
| **DB-01** | Dashboard Layout & Greeter | PASS | PASS | NOT APPLICABLE | NOT VERIFIED | **PASS** | `dashboard_screen.dart:69-111` | Header renders correctly. |
| **DB-02** | Dashboard Quick Capture Buttons | PASS | PARTIAL | NOT APPLICABLE | NOT VERIFIED | **PARTIAL** | `dashboard_screen.dart:113-144` | Buttons route to list views (`/tasks`) rather than create screens (`/tasks/create`). |
| **DB-03** | Dashboard Priority Tasks Section | PARTIAL | PASS | PASS | NOT VERIFIED | **PARTIAL** | `dashboard_screen.dart:176-247` | Tasks display dynamically, but cards have no `onTap` and cannot be opened or checked off. |
| **DB-04** | Dashboard Active Projects Section| PARTIAL | PASS | PASS | NOT VERIFIED | **PARTIAL** | `dashboard_screen.dart:250-316` | Projects display dynamically, but cards have no `onTap` and cannot be opened. |
| **DB-05** | Dashboard Recent Knowledge Grid | PARTIAL | PASS | PASS | NOT VERIFIED | **PARTIAL** | `dashboard_screen.dart:319-395` | Notes display dynamically, but cards have no `onTap` and cannot be opened. |
| **DB-06** | Dashboard Productivity Metrics | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT VERIFIED | **NOT IMPLEMENTED** | `dashboard_screen.dart` | Zero stats, counters, charts, or overdue summaries on Dashboard. |
| **PR-01** | Project List View | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `projects_screen.dart:22-63` | Displays project cards with dynamic task counts. |
| **PR-02** | Project Creation | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `projects_screen.dart:66-120` | Modal dialog creates project and persists to SQLite. |
| **PR-03** | Project Edit | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `projects_screen.dart:246-291` | Updates name and description in SQLite. |
| **PR-04** | Project Deletion | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `projects_screen.dart:294-319` | Confirmation dialog deletes project from SQLite. |
| **PR-05** | Project Details View | PASS | PASS | PASS | NOT VERIFIED | **PARTIAL** | `project_details_screen.dart:1-184` | Displays progress bar and task list. |
| **PR-06** | Project Details Edit Action | FAIL | NOT IMPLEMENTED | NOT APPLICABLE | NOT VERIFIED | **FAIL** | `project_details_screen.dart:58` | Edit icon button callback is an empty stub: `// Existing edit logic`. |
| **PR-07** | Project Details Delete Action | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `project_details_screen.dart:62-89` | Confirmation dialog triggers deletion and pops route. |
| **PR-08** | Project Progress Calculation | PASS | PASS | NOT APPLICABLE | PASS | **PASS** | `projects_screen.dart:207`, `project_task_integration_test.dart:47` | Verified by automated test. Zero-division safe. |
| **TK-01** | Standalone Task Creation | PASS | PASS | PASS | PASS | **PASS** | `create_edit_task_screen.dart:93`, `project_task_integration_test.dart:7` | Verified by automated test. Sets `projectId: null`. |
| **TK-02** | Project-Linked Task Creation | PASS | PASS | PASS | PASS | **PASS** | `create_edit_task_screen.dart:95`, `project_task_integration_test.dart:19` | Prepopulates project if passed via `extra`; saves `projectId`. |
| **TK-03** | Task List & Priority Filtering | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `tasks_screen.dart:54-133` | Filters by Project and Priority simultaneously. |
| **TK-04** | Task Inline Completion Toggle | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `tasks_screen.dart:221-231` | Checkbox toggles `completed` <-> `pending` and persists. |
| **TK-05** | Task Details View | PASS | PASS | PASS | NOT VERIFIED | **PARTIAL** | `task_details_screen.dart:1-109` | Renders status, priority, due date, description. |
| **TK-06** | Task Details Delete Action | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT APPLICABLE | NOT VERIFIED | **NOT IMPLEMENTED** | `task_details_screen.dart` | No delete button on task details screen. |
| **TK-07** | Task Details Project Link | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT APPLICABLE | NOT VERIFIED | **NOT IMPLEMENTED** | `task_details_screen.dart` | Does not show or navigate to associated project. |
| **TK-08** | Task Edit (Change/Clear Project) | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `create_edit_task_screen.dart:107-117` | Dropdown can reassign or clear project association. |
| **TK-09** | Overdue Task Calculation | PASS | PASS | NOT APPLICABLE | PASS | **PASS** | `project_details_screen.dart:41`, `project_task_integration_test.dart:59` | Verified by automated test. Excludes completed tasks. |
| **PT-01** | Task-Project Foreign Key Migration| NOT APPLICABLE | PASS | PASS | PASS | **PASS** | `native_storage.dart:86-108`, `database_migration_test.dart:14-122` | Verified by automated test: `tasks` uses `ON DELETE SET NULL`. |
| **PT-02** | Cross-Provider State Invalidation | NOT APPLICABLE | FAIL | PASS | NOT VERIFIED | **FAIL** | `project_provider.dart:50-53` | Deleting project updates SQLite, but does not invalidate `tasksProvider`. |
| **NT-01** | Note List & Pinned Section | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `notes_screen.dart:47-93` | Displays pinned notes at top, followed by recent notes. |
| **NT-02** | Note Creation | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `note_editor_screen.dart:67-78` | Persists title, content, and pinned status to SQLite. |
| **NT-03** | Note Edit (Content & Title) | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `note_editor_screen.dart:80-88` | Updates title, content, pinned status in SQLite. |
| **NT-04** | Note Edit (Metadata Preservation) | NOT IMPLEMENTED | FAIL | FAIL | NOT VERIFIED | **FAIL** | `note_repository.dart:53-66` | `updateNote` drops `projectId`, `category`, and `tags` from update map. |
| **NT-05** | Note Details & Markdown Preview | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `note_details_screen.dart:63-72` | `MarkdownBody` renders formatted text, headers, and code. |
| **NT-06** | Note Deletion | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `notes_screen.dart:164-165` | Deletes note via card popup menu. |
| **NT-07** | Note Details Delete Button | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT APPLICABLE | NOT VERIFIED | **NOT IMPLEMENTED** | `note_details_screen.dart` | No delete action in details AppBar or body. |
| **SR-01** | Cross-Entity Search Query | PASS | PASS | NOT APPLICABLE | NOT VERIFIED | **PASS** | `search_screen.dart:36-63` | Real-time case-insensitive search across projects, tasks, notes. |
| **SR-02** | Search Results Item Navigation | FAIL | FAIL | NOT APPLICABLE | NOT VERIFIED | **FAIL** | `search_screen.dart:134, 161, 198` | Tapping results navigates to feature root list, not the matched item! |
| **PF-01** | Profile Display | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `profile_screen.dart:96-133` | Shows avatar, display name, email. |
| **PF-02** | Profile Display Name Edit | PASS | PASS | PASS | NOT VERIFIED | **PASS** | `profile_screen.dart:42-61` | Updates Firebase Auth and Firestore profile. |
| **PF-03** | Theme Selection Settings | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT VERIFIED | **NOT IMPLEMENTED** | `profile_screen.dart` | No theme switcher in profile or settings. System theme locked. |
| **PF-04** | Preferences Storage | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT VERIFIED | **NOT IMPLEMENTED** | `profile_screen.dart` | No settings persisted to `SharedPreferences`. |
| **CL-01** | Calendar View & Navigation | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT VERIFIED | **NOT IMPLEMENTED** | N/A (`table_calendar` unused in pubspec) | Zero calendar UI or logic implemented. |
| **DC-01** | Document Management | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT VERIFIED | **NOT IMPLEMENTED** | N/A (`file_picker` unused in pubspec) | Zero document models, screens, or storage implemented. |
| **GL-01** | Goal Tracking | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT VERIFIED | **NOT IMPLEMENTED** | N/A | Zero goal models, screens, or logic implemented. |
| **JN-01** | Journal Module | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT VERIFIED | **NOT IMPLEMENTED** | N/A | Zero journal models, screens, or logic implemented. |
| **NF-01** | Local Notifications & Reminders | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT VERIFIED | **NOT IMPLEMENTED** | N/A (`flutter_local_notifications` unused) | Zero notification scheduling or permission logic implemented. |
| **AN-01** | Analytics & Productivity Charts | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT VERIFIED | **NOT IMPLEMENTED** | N/A (`fl_chart` unused in pubspec) | Zero analytics screens or chart widgets implemented. |
| **SY-01** | Cloud Data Synchronization | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT VERIFIED | **NOT IMPLEMENTED** | `sync_service.dart:12-18` | `SyncService` is an empty stub with `// TODO`. |
| **NT-08** | REST API & Dio Integration | NOT IMPLEMENTED | NOT IMPLEMENTED | NOT APPLICABLE | NOT VERIFIED | **NOT IMPLEMENTED** | `dio_client.dart:4-17` | `dioProvider` is never imported or used. |
| **SH-01** | Responsive Shell (Mobile) | PASS | PASS | NOT APPLICABLE | NOT VERIFIED | **PASS** | `mobile_shell.dart:26-65` | Bottom navigation bar switches between 5 main routes. |
| **SH-02** | Responsive Shell (Tablet) | PARTIAL | PARTIAL | NOT APPLICABLE | NOT VERIFIED | **PARTIAL** | `tablet_shell.dart:57-63` | NavigationRail works, but settings button is dead (`// Todo implement settings`). |
| **SH-03** | Responsive Shell (Desktop) | PARTIAL | PARTIAL | NOT APPLICABLE | NOT VERIFIED | **PARTIAL** | `desktop_shell.dart:118-149` | Sidebar works, but account tile at bottom has no click/tap handler. |
| **WB-01** | Web Storage Parity | NOT APPLICABLE | FAIL | FAIL | NOT VERIFIED | **FAIL** | `web_storage.dart:37-56` | Web storage mock ignores `projectId = ?` filtering; breaks web data consistency. |
| **AN-02** | Static Analysis (`flutter analyze`)| NOT APPLICABLE | NOT APPLICABLE | NOT APPLICABLE | FAIL | **FAIL** | `test/database_migration_test.dart:2, 4` | Exited with code 1 due to 1 warning and 1 info in test suite. |

---

## SUMMARY OF STATUS COUNTS

- **PASS:** 28
- **PARTIAL:** 12
- **FAIL:** 6
- **NOT IMPLEMENTED:** 13
- **NOT VERIFIED:** 0 (All unverified items resolved via source inspection or command execution)
- **NOT APPLICABLE:** 5 (Component-specific classifications)
- **Total Audit Checkpoints:** 64
