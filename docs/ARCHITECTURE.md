# MEMENTO — SYSTEM ARCHITECTURE SPECIFICATION

## 1. Architectural Philosophy

Memento is built upon **Clean Architecture** combined with a **Feature-First modularization** approach.
The design enforces:
- **Separation of Concerns:** Business logic is decoupled from UI rendering and platform-specific data access.
- **Testability:** Core domain logic, calculations, and data serialization can be tested independently without requiring a device or UI engine.
- **Offline-First Resilience:** The app relies on a local relational SQLite database (`memento.db`) as the primary data store, ensuring zero-latency access and complete offline capability.

---

## 2. Layered Structure

```
Features Layer (e.g., tasks, projects, notes, goals, calendar, documents, journal)
┌────────────────────────────────────────────────────────┐
│                   Presentation Layer                   │
│   Screens, Widgets, Dialogs, State Views               │
│   Driven by Riverpod (AsyncNotifier / Notifier)        │
└───────────────────────────┬────────────────────────────┘
                            │ Calls
┌───────────────────────────▼────────────────────────────┐
│                      Domain Layer                      │
│   Pure Entities (Data models, helper calculations)     │
│   Abstract Repository Contracts                        │
└───────────────────────────┬────────────────────────────┘
                            │ Implemented by
┌───────────────────────────▼────────────────────────────┐
│                       Data Layer                       │
│   Repository Implementations                           │
│   Local Data Sources (SQLite via DatabaseHelper)       │
│   Remote Data Sources (Firebase Auth / Dio REST API)   │
└────────────────────────────────────────────────────────┘
```

---

## 3. State Management with Riverpod 3

Memento uses **Flutter Riverpod 3**:
- **AsyncNotifierProvider:** Used for asynchronous collections (e.g. `projectsProvider`, `tasksProvider`, `notesProvider`, `goalsProvider`, `calendarEventsProvider`, `documentsProvider`, `journalEntriesProvider`, `exploreQuotesProvider`).
  - Automatically manages `AsyncValue.loading()`, `AsyncValue.error()`, and `AsyncValue.data()`.
  - Guarantees immediate UI updates after mutations via reactive loading methods.
- **Provider:** Used for dependency injection (singletons like `DatabaseHelper`, `dioProvider`, `notificationServiceProvider`, and pure selectors like `analyticsProvider`).
- **NotifierProvider:** Used for synchronous state management with persistent side-effects, such as `themeModeProvider` which reads and writes to `SharedPreferences`.

---

## 4. Routing & Shell Navigation with GoRouter

Navigation is declared centrally in `lib/core/router/app_router.dart`:
- **Deep Linking & Path Parameters:** Supports parametrized routes (e.g. `/projects/:id`, `/tasks/:id`, `/notes/:id`).
- **ShellRoute:** Wraps top-level pages inside `ResponsiveShell`, which dynamically selects:
  - `MobileShell` (with modern bottom `NavigationBar` showing primary productivity tabs).
  - `TabletShell` (with side `NavigationRail` and logo header).
  - `DesktopShell` (with expansive persistent left sidebar, workspace sections, and account profile card).
- **Authentication Guards:** A reactive `redirect` hook watches `authStateProvider`. Unauthenticated users are redirected to `/login`, while authenticated users accessing auth routes are forwarded to `/home`.

---

## 5. Persistence & SQLite Migration Architecture

Local persistence is encapsulated in `NativeStorageAdapter` and exposed through `DatabaseHelper`:
- Foreign keys are explicitly enforced: `PRAGMA foreign_keys = ON`.
- Schema upgrades are managed in `_onUpgrade(Database db, int oldVersion, int newVersion)`:
  - **Version 1:** Initial baseline.
  - **Version 2:** Re-created `tasks` table with `FOREIGN KEY (projectId) REFERENCES projects (id) ON DELETE SET NULL`.
  - **Version 3:** Created `goals`, `events`, `documents`, and `journal_entries` tables using `CREATE TABLE IF NOT EXISTS` blocks.
- Backward compatibility is strictly guaranteed: existing user tasks and projects are preserved when upgrading from previous schemas.

---

## 6. Remote I/O and External Integration

- **Firebase Authentication:** Handles user identity, token refresh, and auth state broadcast.
- **Cloud Firestore:** Backs user profile metadata (`local_users` sync).
- **Centralized Dio Client:** Configured with 15-second connect/receive timeouts, JSON headers, and interceptor capability for public API consumption (`dummyjson.com/quotes`).
