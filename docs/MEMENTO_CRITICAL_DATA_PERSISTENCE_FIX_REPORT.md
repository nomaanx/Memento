# Memento — Critical Data Persistence Investigation & Diagnostic Report

## 1. Database Path & Storage Architecture
- **Android / Native**: `NativeStorageAdapter` (`lib/core/storage/native_storage.dart`) opens `memento.db` inside `getApplicationDocumentsDirectory()` (persistent app-private storage, not a temporary/cache directory) with `sqflite` (`version: 4`, `PRAGMA foreign_keys = ON`).
- **Web**: `WebStorageAdapter` (`lib/core/storage/web_storage.dart`) persists table JSON under `db_<table>` keys in `SharedPreferences` (`localStorage`).

## 2. Destructive Operations Audit
- No `deleteDatabase()` calls exist in `lib/`.
- `DROP TABLE tasks` in `native_storage.dart:182` only runs inside `_onUpgrade` when `oldVersion < 2` after copying rows to `tasks_new`.
- `AuthLocalDataSourceImpl.clearUserProfile()` on logout only clears the `user_profile` cache and does **not** delete tasks, projects, goals, notes, journal entries, calendar events, or focus sessions.
- `PreferencesStorage.clear()` is not called on logout or startup.

## 3. Changes Made
- Added non-destructive startup diagnostic logging in `lib/core/storage/native_storage.dart` (`[DB_DIAGNOSTIC]`) that logs:
  - Resolved `memento.db` path
  - Whether the file existed before `openDatabase()` and its byte size
  - Table names and row counts after opening

## 4. Verification Status
- `flutter analyze` & `flutter test`: **PASS** (136 tests, including `test/database_migration_test.dart`).
- **Physical Android force-stop / restart / logout-login**: **PARTIAL** (not executed on hardware in this session because no Android device was connected via ADB/`flutter devices`).
