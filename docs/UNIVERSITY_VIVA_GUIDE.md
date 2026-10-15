# MEMENTO — TECHNICAL VIVA & ORAL EXAMINATION PREPARATION GUIDE

This guide prepares students for technical viva voce examinations covering the Memento project, its architecture, Dart, Flutter, Riverpod, SQLite, Firebase, and REST API integration.

---

### Q1: What is Null Safety in Dart and how does Memento use it?
**Answer:** Dart uses sound null safety, meaning types are non-nullable by default. A variable cannot contain `null` unless explicitly marked with `?` (e.g., `String? description`). This guarantees that null reference exceptions are caught at compile time rather than causing runtime crashes. In Memento, optional fields like task due dates, note categories, and project foreign keys are typed as nullable (`DateTime?`, `String?`) and checked before use.

---

### Q2: Explain the difference between `StatelessWidget` and `StatefulWidget` in Flutter.
**Answer:** 
- A **`StatelessWidget`** is immutable. Its configuration and appearance cannot change once built (e.g., `_StatCard`, `_buildLegend`).
- A **`StatefulWidget`** maintains a separate mutable `State` object that persists across widget rebuilds. Calling `setState()` triggers the framework to redraw the widget with updated values (e.g., dialog forms with controllers in `_showCreateEditGoalDialog`).
- In Riverpod, we use `ConsumerWidget` (stateless with ref) and `ConsumerStatefulWidget` (stateful with ref).

---

### Q3: What is Riverpod and why is it preferred over Provider?
**Answer:** Riverpod is a reactive, compile-safe state management library created by the author of Provider. Unlike Provider, Riverpod:
1. Does not depend on the Flutter widget tree or `BuildContext` to read providers.
2. Catches missing providers and circular dependencies at compile time.
3. Automatically disposes and caches state using providers like `AsyncNotifierProvider`.
4. Supports seamless asynchronous data handling via `AsyncValue` (representing `loading`, `error`, and `data` states).

---

### Q4: How does navigation work in Memento using GoRouter?
**Answer:** Memento uses GoRouter for declarative, URL-based routing.
- **ShellRoute:** Renders top-level navigation shells (`MobileShell`, `TabletShell`, `DesktopShell`) that persist while child routes change.
- **Parametrized Routes:** Passes path arguments such as `/projects/:id` and `/tasks/:id`.
- **Auth Redirect Guards:** The router's `redirect` callback listens to `authStateProvider`. If an unauthenticated user attempts to access protected routes, they are redirected to `/login`.

---

### Q5: How is local data stored in Memento, and how do database migrations work?
**Answer:** Local relational data is stored in SQLite using the `sqflite` package.
- Memento implements a versioned database schema (`NativeStorageAdapter`) with foreign keys enabled (`PRAGMA foreign_keys = ON`).
- **Migration Strategy:** The `onUpgrade` hook manages sequential updates:
  - **Version 1 to 2:** Migrated the `tasks` table from `ON DELETE CASCADE` to `ON DELETE SET NULL`, ensuring deleting a project does not delete its tasks.
  - **Version 2 to 3:** Added `goals`, `events`, `documents`, and `journal_entries` tables using `CREATE TABLE IF NOT EXISTS`, preserving all existing user records.

---

### Q6: What happens to tasks when a project is deleted in Memento?
**Answer:** Because of the foreign key rule `ON DELETE SET NULL`, deleting a project automatically updates the `projectId` of all associated tasks in SQLite to `NULL`. The Riverpod `ProjectsNotifier` immediately reloads `tasksProvider` after project deletion so that the in-memory state and UI reflect that the tasks are now standalone.

---

### Q7: When is SharedPreferences used versus SQLite?
**Answer:**
- **SharedPreferences** is an asynchronous key-value store intended strictly for small, lightweight user preferences, such as the selected theme mode (`system`, `light`, or `dark`).
- **SQLite** is an ACID-compliant relational database intended for structured application data with relationships, sorting, and indexing (such as projects, tasks, notes, goals, events, documents, and journals).

---

### Q8: How does Firebase Authentication integrate with the application?
**Answer:** Firebase Auth acts as the single source of truth for user identity.
- It provides email/password registration, login, email verification, password reset, and Google Sign-In.
- When an account logs in, the `authStateProvider` detects the user and broadcasts their `uid`.
- SQLite queries filter records by `where: 'userId = ?'` using the authenticated user's ID, guaranteeing privacy and data ownership between accounts.

---

### Q9: How is the REST API requirement demonstrated in Memento?
**Answer:** In the Explore module (`/explore`), Memento demonstrates HTTP networking using **Dio**:
- A centralized `DioClient` configures timeouts and headers.
- It connects to `https://dummyjson.com/quotes` and fetches inspirational quotes.
- Responses are deserialized into typed `Quote` domain models via `Quote.fromJson()`.
- Users can copy quotes or save them directly into their local Memento knowledge base as notes with a single tap.

---

### Q10: What is the purpose of Clean Architecture in Memento?
**Answer:** Clean Architecture separates the codebase into Domain, Data, and Presentation layers:
- The **Domain layer** defines the core entities and repository interfaces with no dependencies on Flutter or SQLite.
- The **Data layer** implements these interfaces by querying SQLite, Dio, or Firebase.
- The **Presentation layer** displays UI widgets driven by Riverpod notifiers.
This ensures high maintainability and allows comprehensive automated unit testing without launching an emulator.

---

### Q11: How are automated tests structured in this project?
**Answer:** The test suite contains 19 automated tests covering:
1. **Migration Tests:** Verifying schema upgrades from v1 to v2 and v2 to v3 using in-memory SQLite FFI databases.
2. **Integration Tests:** Verifying task assignment to projects and progress calculations.
3. **Domain Logic Tests:** Testing progress clamping and zero-division handling for goals and projects.
4. **Data Integrity Tests:** Ensuring note updates do not erase `projectId`, `category`, or `tags`.
5. **JSON Tests:** Testing REST API parsing and fallback handling.

---

### Q12: How is the Android release APK generated?
**Answer:** The release APK is generated using the command:
```bash
flutter build apk --release
```
This invokes Gradle, compiles the Dart application code into native ARM/AArch64 machine code via Ahead-of-Time (AOT) compilation, strips debug symbols, optimizes assets, and bundles them into an unsigned release APK ready for device installation.
