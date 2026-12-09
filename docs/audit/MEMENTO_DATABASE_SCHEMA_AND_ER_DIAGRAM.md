# Memento — Database Schema & ER Diagram

## Overview
- **Engine**: SQLite (`sqflite` / `sqflite_common_ffi` for desktop/test)
- **Helper**: `DatabaseHelper` (`lib/core/database/database_helper.dart`)
- **Account Isolation**: Every user-owned table stores `userId` (Firebase Auth UID) and queries filter by `userId`.
- **Migrations**: Verified v1 -> v2 -> v3 -> v4 in `test/database_migration_test.dart` (including `ON DELETE SET NULL` foreign keys).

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
