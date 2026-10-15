# MEMENTO — BUGS, DEFECTS, AND IMPLEMENTATION GAPS

**Project:** Memento — A Digital Second Brain  
**Directory:** `D:\Development\Projects\memento`  
**Audit Date:** October 14, 2026  

---

### SEVERITY RATING SYSTEM
- **P0 — Critical Blocker:** Data loss, authentication failure, crash, security/data isolation vulnerability, or build failure.
- **P1 — Major Gap:** Core promised functionality broken, misdirected navigation, or dead interactive control in primary flow.
- **P2 — Important Usability/Reliability:** Missing secondary actions, state staleness, lifecycle risk, or test coverage absence.
- **P3 — Minor Polish / Optional:** Visual imperfection, missing optional settings, or dead code cleanup.

---

## 1. P0 DEFECTS (CRITICAL BLOCKERS)

### BUG-P0-01: Android Release Build Network Permission Missing
- **Severity:** P0
- **Feature:** Android Release Build & Firebase Connectivity
- **Description:** `android/app/src/main/AndroidManifest.xml` does not declare the `android.permission.INTERNET` permission. In Flutter, the debug runner manifest automatically includes this permission, but release builds (`flutter build apk --release` or `flutter build appbundle`) will compile without it. When installed on devices in release mode, all Firebase Authentication, Firestore, and network calls will fail with socket exceptions.
- **Evidence:** `android/app/src/main/AndroidManifest.xml:1-46` lacks `<uses-permission android:name="android.permission.INTERNET"/>`.
- **Affected File:** [AndroidManifest.xml](file:///D:/Development/Projects/memento/android/app/src/main/AndroidManifest.xml#L1-L10)
- **User Impact:** The app cannot be distributed or demonstrated in release mode; users cannot log in or register on release APKs.
- **Recommended Remediation:** Add `<uses-permission android:name="android.permission.INTERNET"/>` directly below `<manifest>` in `android/app/src/main/AndroidManifest.xml`.
- **Dependencies:** None.
- **Blocks Final Review:** **YES**

### BUG-P0-02: Static Analysis (`flutter analyze`) Exits With Failure Code 1
- **Severity:** P0
- **Feature:** Code Quality & CI/CD Pipeline
- **Description:** Executing `flutter analyze` returns exit code 1 due to 1 warning (`unused_import`) and 1 info (`unnecessary_import`) in `test/database_migration_test.dart`.
- **Evidence:**
  ```
  Analyzing memento...
     info - The import of 'package:sqflite/sqflite.dart' is unnecessary because all of the used elements are also provided by the import of 'package:sqflite_common_ffi/sqflite_ffi.dart'. Try removing the import directive - test\database_migration_test.dart:2:8 - unnecessary_import
  warning - Unused import: 'package:memento/core/storage/native_storage.dart'. Try removing the import directive - test\database_migration_test.dart:4:8 - unused_import
  2 issues found.
  ```
- **Affected File:** [database_migration_test.dart](file:///D:/Development/Projects/memento/test/database_migration_test.dart#L2-L4)
- **User Impact:** Any automated evaluation, CI/CD pipeline, or formal review verifying code health via `flutter analyze` will fail.
- **Recommended Remediation:** Remove unused and redundant import lines in `test/database_migration_test.dart`.
- **Dependencies:** None.
- **Blocks Final Review:** **YES**

### BUG-P0-03: Note Update Drops Metadata (Data Loss Scenario)
- **Severity:** P0
- **Feature:** Notes Persistence
- **Description:** When updating a note via `NoteRepository.updateNote()`, the SQL update statement only updates `title`, `content`, `pinned`, and `updatedAt`. Any assigned `projectId`, `category`, or `tags` on the note are completely omitted from the update values. If metadata was previously attached, updating the note will cause the repository to ignore those fields, causing subtle data divergence or permanently discarding metadata changes.
- **Evidence:** `lib/features/notes/data/repositories/note_repository.dart:53-66`:
  ```dart
  Future<void> updateNote(Note note) async {
    final db = await _dbHelper.database;
    await db.update(
      'notes',
      {
        'title': note.title,
        'content': note.content,
        'pinned': note.pinned ? 1 : 0,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }
  ```
- **Affected File:** [note_repository.dart](file:///D:/Development/Projects/memento/lib/features/notes/data/repositories/note_repository.dart#L53-L66)
- **User Impact:** Data loss of note associations and categorization whenever a note is edited.
- **Recommended Remediation:** Update `updateNote` to include `projectId`, `category`, and `tags` in the values map.
- **Dependencies:** None.
- **Blocks Final Review:** **YES**

---

## 2. P1 DEFECTS (MAJOR FUNCTIONALITY & NAVIGATION GAPS)

### BUG-P1-01: Search Results Navigate to Feature Roots Instead of Item Details
- **Severity:** P1
- **Feature:** Global Search Navigation
- **Description:** When a user taps a search result on `SearchScreen`, the `onTap` handler navigates to the root screen (`/projects`, `/tasks`, `/notes`) instead of opening the specific item detail route (`/projects/:id`, `/tasks/:id`, `/notes/:id`).
- **Evidence:** `lib/features/search/presentation/screens/search_screen.dart`:
  - Line 134: `onTap: () => context.push('/projects')`
  - Line 161: `onTap: () => context.push('/tasks')`
  - Line 198: `onTap: () => context.push('/notes')`
- **Affected File:** [search_screen.dart](file:///D:/Development/Projects/memento/lib/features/search/presentation/screens/search_screen.dart#L134-L198)
- **User Impact:** Search is non-functional as a discovery tool; users cannot open items they find.
- **Recommended Remediation:** Update callbacks to `context.push('/projects/${p.id}')`, `context.push('/tasks/${t.id}')`, and `context.push('/notes/${n.id}')`.
- **Dependencies:** None.
- **Blocks Final Review:** **YES**

### BUG-P1-02: Dashboard Cards Are Completely Non-Interactive (Dead Cards)
- **Severity:** P1
- **Feature:** Dashboard Usability
- **Description:** The cards rendered in "Priority Focus", "Active Projects", and "Recent Knowledge" on `DashboardScreen` do not define `onTap` callbacks or click listeners. Clicking or tapping a pending task, active project, or recent note produces no action.
- **Evidence:** `lib/features/dashboard/presentation/screens/dashboard_screen.dart`:
  - Line 203: `MementoCard` has no `onTap` parameter.
  - Line 276: `MementoCard` has no `onTap` parameter.
  - Line 350: `MementoCard` has no `onTap` parameter.
- **Affected File:** [dashboard_screen.dart](file:///D:/Development/Projects/memento/lib/features/dashboard/presentation/screens/dashboard_screen.dart#L203-L350)
- **User Impact:** Users cannot navigate from their primary dashboard into any of their displayed workspaces, tasks, or notes.
- **Recommended Remediation:** Pass `onTap: () => context.push('/tasks/${task.id}')`, `onTap: () => context.push('/projects/${project.id}')`, and `onTap: () => context.push('/notes/${note.id}')` to the corresponding `MementoCard` widgets.
- **Dependencies:** None.
- **Blocks Final Review:** **YES**

### BUG-P1-03: Dashboard Quick Capture Buttons Misrouted
- **Severity:** P1
- **Feature:** Quick Capture
- **Description:** The three quick-action buttons on the dashboard ("Task", "Note", "Project") navigate to index list views instead of creation forms.
- **Evidence:** `lib/features/dashboard/presentation/screens/dashboard_screen.dart:121, 130, 139`:
  - Task button: `context.push('/tasks')` instead of `/tasks/create`.
  - Note button: `context.push('/notes')` instead of `/notes/create`.
  - Project button: `context.push('/projects')` instead of opening the create project dialog.
- **Affected File:** [dashboard_screen.dart](file:///D:/Development/Projects/memento/lib/features/dashboard/presentation/screens/dashboard_screen.dart#L121-L139)
- **User Impact:** Defeats the purpose of "quick capture," requiring extra clicks to start creating.
- **Recommended Remediation:** Update routes to `/tasks/create`, `/notes/create`, and trigger the project dialog or dedicated create route.
- **Dependencies:** None.
- **Blocks Final Review:** **NO** (P1 for usability)

### BUG-P1-04: Dead Edit Button in Project Details Screen
- **Severity:** P1
- **Feature:** Project Details
- **Description:** The Edit icon button in the AppBar of `ProjectDetailsScreen` has an empty stub callback.
- **Evidence:** `lib/features/projects/presentation/screens/project_details_screen.dart:56-60`:
  ```dart
  IconButton(
    icon: const Icon(Icons.edit),
    onPressed: () {
      // Existing edit logic
    },
  )
  ```
- **Affected File:** [project_details_screen.dart](file:///D:/Development/Projects/memento/lib/features/projects/presentation/screens/project_details_screen.dart#L56-L60)
- **User Impact:** Tapping edit on a project detail page does nothing.
- **Recommended Remediation:** Open `_showEditProjectDialog` or a dedicated edit modal passing the current project.
- **Dependencies:** None.
- **Blocks Final Review:** **YES**

### BUG-P1-05: Web Storage Mock Discards Compound WHERE Queries
- **Severity:** P1
- **Feature:** Web Platform Compatibility
- **Description:** `WebStorageAdapter.query()` only supports exact string comparisons for `where == 'userId = ?'` and `where == 'id = ?'`. Any compound query—specifically `where: 'projectId = ?'` or multi-condition queries—fails matching and returns the entire un-filtered table.
- **Evidence:** `lib/core/storage/web_storage.dart:46-53`.
- **Affected File:** [web_storage.dart](file:///D:/Development/Projects/memento/lib/core/storage/web_storage.dart#L46-L53)
- **User Impact:** On web builds, project task filtering is broken; tasks from all projects appear inside every single project view.
- **Recommended Remediation:** Enhance `WebStorageAdapter.query()` to evaluate arbitrary where conditions, or adopt `sqflite_common_ffi_web` with SQLite Wasm.
- **Dependencies:** None.
- **Blocks Final Review:** **YES** (for Web target)

---

## 3. P2 DEFECTS (USABILITY, ARCHITECTURE & RELIABILITY GAPS)

### BUG-P2-01: Form Text Controller Reinitialization During Dependency Updates
- **Severity:** P2
- **Feature:** Task & Note Editing Forms
- **Description:** In both `CreateEditTaskScreen` and `NoteEditorScreen`, `TextEditingController` instances are instantiated inside `didChangeDependencies()` without checking whether the controllers have already been initialized. If any Riverpod provider or inherited theme widget updates while the user is actively typing, `didChangeDependencies()` executes again, instantiating new controllers with the original database text and discarding unsaved user input.
- **Evidence:**
  - `lib/features/tasks/presentation/screens/create_edit_task_screen.dart:43-62`
  - `lib/features/notes/presentation/screens/note_editor_screen.dart:34-52`
- **Affected Files:**
  - [create_edit_task_screen.dart](file:///D:/Development/Projects/memento/lib/features/tasks/presentation/screens/create_edit_task_screen.dart#L43-L62)
  - [note_editor_screen.dart](file:///D:/Development/Projects/memento/lib/features/notes/presentation/screens/note_editor_screen.dart#L34-L52)
- **User Impact:** Sporadic loss of typed text during form editing.
- **Recommended Remediation:** Initialize controllers in `initState()` or check `_isInitialized` boolean before assigning new controllers.
- **Dependencies:** None.
- **Blocks Final Review:** **NO**

### BUG-P2-02: Riverpod User Scoping Uses `ref.read` Instead of `ref.watch`
- **Severity:** P2
- **Feature:** State Management & User Isolation
- **Description:** In `ProjectsNotifier`, `TasksNotifier`, and `NotesNotifier`, user ID is retrieved using `ref.read`:
  ```dart
  String get _userId => ref.read(authStateProvider.notifier).currentUser?.uid ?? '';
  ```
  Because the notifier reads rather than watches the auth state, the providers do not automatically rebuild when a user logs in, logs out, or switches accounts.
- **Evidence:**
  - `lib/features/projects/presentation/providers/project_provider.dart:26-27`
  - `lib/features/tasks/presentation/providers/task_provider.dart:26-27`
  - `lib/features/notes/presentation/providers/note_provider.dart:19-20`
- **Affected Files:** [project_provider.dart](file:///D:/Development/Projects/memento/lib/features/projects/presentation/providers/project_provider.dart#L26), [task_provider.dart](file:///D:/Development/Projects/memento/lib/features/tasks/presentation/providers/task_provider.dart#L26), [note_provider.dart](file:///D:/Development/Projects/memento/lib/features/notes/presentation/providers/note_provider.dart#L19)
- **User Impact:** Logging into an account after logout does not load the new account's data until the application is restarted.
- **Recommended Remediation:** Watch `authStateProvider` inside the `build()` method of each notifier.
- **Dependencies:** None.
- **Blocks Final Review:** **NO**

### BUG-P2-03: Stale In-Memory Tasks on Project Deletion
- **Severity:** P2
- **Feature:** Project-Task State Synchronization
- **Description:** When `deleteProject(id)` is executed on `ProjectsNotifier`, it invokes `_repository.deleteProject(id)` and refreshes `projectsProvider`. In SQLite, tasks have their `projectId` set to `null` by the foreign key constraint. However, `tasksProvider` is not refreshed, leaving in-memory task state displaying stale project associations until a manual reload occurs.
- **Evidence:** `lib/features/projects/presentation/providers/project_provider.dart:50-53`.
- **Affected File:** [project_provider.dart](file:///D:/Development/Projects/memento/lib/features/projects/presentation/providers/project_provider.dart#L50-L53)
- **User Impact:** Tasks still show up in memory as attached to deleted projects until screen refresh.
- **Recommended Remediation:** Call `ref.read(tasksProvider.notifier).loadTasks()` inside `deleteProject()`.
- **Dependencies:** None.
- **Blocks Final Review:** **NO**

### BUG-P2-04: Missing Task and Note Details Actions
- **Severity:** P2
- **Feature:** Task & Note Details Screens
- **Description:** `TaskDetailsScreen` lacks a delete button and inline completion toggle. `NoteDetailsScreen` lacks a delete button. These actions are only accessible from card overflow popups in the list screens.
- **Evidence:**
  - `lib/features/tasks/presentation/screens/task_details_screen.dart:28-36`
  - `lib/features/notes/presentation/screens/note_details_screen.dart:29-45`
- **Affected Files:** [task_details_screen.dart](file:///D:/Development/Projects/memento/lib/features/tasks/presentation/screens/task_details_screen.dart), [note_details_screen.dart](file:///D:/Development/Projects/memento/lib/features/notes/presentation/screens/note_details_screen.dart)
- **User Impact:** Inconsistent user experience; users cannot delete an item from its own detail screen.
- **Recommended Remediation:** Add Delete action to AppBar actions in both detail screens.
- **Dependencies:** None.
- **Blocks Final Review:** **NO**

### BUG-P2-05: Missing Note Metadata Editing Fields in UI
- **Severity:** P2
- **Feature:** Note Editor Screen
- **Description:** `NoteEditorScreen` provides text fields only for `title` and `content`, plus a toggle for `pinned`. There are no UI controls to select a project, assign a category, or enter tags, despite these columns existing in the SQLite database schema and `Note` model.
- **Evidence:** `lib/features/notes/presentation/screens/note_editor_screen.dart:120-153`.
- **Affected File:** [note_editor_screen.dart](file:///D:/Development/Projects/memento/lib/features/notes/presentation/screens/note_editor_screen.dart#L120-L153)
- **User Impact:** Notes cannot be linked to projects or categorized via the user interface.
- **Recommended Remediation:** Add project dropdown, category field, and tags chip input to `NoteEditorScreen`.
- **Dependencies:** Fix BUG-P0-03 first.
- **Blocks Final Review:** **NO**

---

## 4. P3 DEFECTS (MINOR POLISH, DEAD CODE & MISSING OPTIONAL FEATURES)

### BUG-P3-01: Tablet Shell Dead Settings Button
- **Severity:** P3
- **Feature:** Layout & Navigation
- **Description:** In `TabletShell`, the settings button on the navigation rail contains commented-out code:
  ```dart
  IconButton(
    icon: const Icon(Icons.settings_outlined),
    onPressed: () {
      // context.go('/settings'); // Todo implement settings
    },
  )
  ```
- **Evidence:** `lib/core/layout/tablet_shell.dart:57-63`.
- **Affected File:** [tablet_shell.dart](file:///D:/Development/Projects/memento/lib/core/layout/tablet_shell.dart#L57-L63)
- **User Impact:** Dead button on tablet devices.
- **Recommended Remediation:** Route to `/profile` or implement settings modal.
- **Dependencies:** None.
- **Blocks Final Review:** **NO**

### BUG-P3-02: Desktop Shell Non-Interactive User Account Tile
- **Severity:** P3
- **Feature:** Desktop Navigation
- **Description:** In `DesktopShell`, the user account section at the bottom of the sidebar is a non-interactive `Padding` and `Row` without an `InkWell` or `onTap` listener.
- **Evidence:** `lib/core/layout/desktop_shell.dart:119-149`.
- **Affected File:** [desktop_shell.dart](file:///D:/Development/Projects/memento/lib/core/layout/desktop_shell.dart#L119-L149)
- **User Impact:** Clicking on the user avatar or "My Account" on desktop does nothing.
- **Recommended Remediation:** Wrap in `InkWell` and navigate to `/profile`.
- **Dependencies:** None.
- **Blocks Final Review:** **NO**

### BUG-P3-03: Dead Code / Unused Providers
- **Severity:** P3
- **Feature:** Codebase Cleanliness
- **Description:** Multiple configured providers and service files are never imported or invoked anywhere in the application:
  - `dioProvider` in `lib/core/network/dio_client.dart`
  - `biometricAuthServiceProvider` in `lib/core/services/biometric_auth_service.dart`
  - `syncServiceProvider` in `lib/core/services/sync_service.dart`
  - `secureStorageServiceProvider` in `lib/core/storage/secure_storage.dart`
- **Evidence:** Repository-wide grep searches show 0 usages across `lib/features/`.
- **User Impact:** Code bloat and misleading capabilities.
- **Recommended Remediation:** Either wire these services into the application or document them as future architecture stubs.
- **Dependencies:** None.
- **Blocks Final Review:** **NO**

---

## 5. COMPLETE LIST OF UNIMPLEMENTED SPECIFICATION GAPS

| Specification / Advertised Feature | Evidence in Repo | Status | Block Review? |
| :--- | :--- | :--- | :--- |
| **Calendar & Event Scheduling** | `table_calendar: ^3.2.1` in `pubspec.yaml`, 0 imports in `lib/` | **NOT IMPLEMENTED** | P1 |
| **Document Management & File Import** | `file_picker: ^12.2.0` in `pubspec.yaml`, 0 imports in `lib/` | **NOT IMPLEMENTED** | P1 |
| **Goal Tracking & Metrics** | Zero references in `lib/` | **NOT IMPLEMENTED** | P1 |
| **Daily Journal Module** | Zero references in `lib/` | **NOT IMPLEMENTED** | P1 |
| **Local Reminders / Push Notifications** | `flutter_local_notifications` in `pubspec.yaml`, 0 imports in `lib/` | **NOT IMPLEMENTED** | P1 |
| **Productivity Analytics & Charts** | `fl_chart: ^1.2.0` in `pubspec.yaml`, 0 imports in `lib/` | **NOT IMPLEMENTED** | P1 |
| **Cloud Synchronization / Offline Queue** | `sync_service.dart` is an empty stub | **NOT IMPLEMENTED** | P1 |
| **REST API Consumer / Dio Endpoints** | `dio_client.dart` has base config only, 0 endpoints | **NOT IMPLEMENTED** | P1 |
| **Theme Selection Settings** | No UI toggle between light/dark mode | **NOT IMPLEMENTED** | P2 |
