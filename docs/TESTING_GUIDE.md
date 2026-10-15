# MEMENTO — AUTOMATED TESTING & VERIFICATION GUIDE

This document outlines the testing strategy, execution instructions, and coverage breakdown for the Memento project.

---

## 1. Prerequisites for Testing

- Flutter SDK (version 3.13.2 or later)
- Dart SDK (version 3.13.2 or later)
- SQLite FFI runtime (supported automatically via `sqflite_common_ffi` during `flutter test`)

---

## 2. Test Execution Commands

### Run Full Test Suite
Executes all 19 automated unit, integration, and migration tests:
```bash
flutter test
```

### Run Migration Tests Specifically
Tests SQLite database migrations from version 1 to 2 and version 2 to 3 with schema upgrade validation:
```bash
flutter test test/database_migration_test.dart
```

### Run Project-Task Integration Tests
Tests task assignment, standalone tasks, progress calculations, and overdue task detection:
```bash
flutter test test/project_task_integration_test.dart
```

### Run Feature Unit Tests
Tests domain entities and repositories for goals, calendar, analytics, notes, and quotes:
```bash
flutter test test/features/
```

### Run Static Analysis
Performs comprehensive static linting and type checking across the entire project:
```bash
flutter analyze
```

---

## 3. Test Coverage Breakdown

| Category | Test Suite | Description | Status |
| :--- | :--- | :--- | :--- |
| **Migration** | `database_migration_test.dart` | Tests v1 to v2 migration and verifies `ON DELETE SET NULL` on project deletion | **PASSED** |
| **Migration** | `database_migration_test.dart` | Tests v2 to v3 migration, verifying new table creation (`goals`, `events`, `documents`, `journal_entries`) and data preservation | **PASSED** |
| **Integration** | `project_task_integration_test.dart` | Standalone task creation without a project (`projectId: null`) | **PASSED** |
| **Integration** | `project_task_integration_test.dart` | Project task creation with valid `projectId` linkage | **PASSED** |
| **Domain Logic** | `project_task_integration_test.dart` | Zero-task project handles 0% progress without division-by-zero errors | **PASSED** |
| **Domain Logic** | `project_task_integration_test.dart` | Progress ratio accurately reflects completed tasks ratio | **PASSED** |
| **Domain Logic** | `project_task_integration_test.dart` | Overdue task identification ignores completed tasks and accurately checks date boundaries | **PASSED** |
| **Data Integrity** | `note_repository_test.dart` | `updateNote()` preserves `projectId`, `category`, and `tags` across updates | **PASSED** |
| **Domain Logic** | `goal_test.dart` | Calculates progress percentage accurately | **PASSED** |
| **Domain Logic** | `goal_test.dart` | Clamps progress percentage to 1.0 (100%) when current exceeds target | **PASSED** |
| **Domain Logic** | `goal_test.dart` | Zero target handling without crash | **PASSED** |
| **Serialization**| `goal_test.dart` | Goal entity toMap / fromMap serialization | **PASSED** |
| **Serialization**| `calendar_event_test.dart` | CalendarEvent toMap / fromMap serialization and all-day flag mapping | **PASSED** |
| **REST / JSON**  | `quote_test.dart` | DummyJSON API quotes JSON parsing | **PASSED** |
| **REST / JSON**  | `quote_test.dart` | Safe fallback handling for null/missing JSON fields | **PASSED** |
| **Analytics**    | `analytics_test.dart` | Analytics completion rate and ratio computations | **PASSED** |
| **Analytics**    | `analytics_test.dart` | Analytics empty dataset safety | **PASSED** |
| **Domain Model** | `project_test.dart` | Project entity instantiation | **PASSED** |

**Summary Result:** 19/19 tests passing (100% pass rate).
