# MEMENTO — DIGITAL SECOND BRAIN FOR PRODUCTIVITY & KNOWLEDGE
## Semester-V University Project Final Comprehensive Technical Report

---

### Project Metadata
- **Project Name:** Memento
- **Subtitle:** A Digital Second Brain for Knowledge, Projects, and Productivity
- **Platform:** Flutter & Dart
- **Target OS:** Android (Primary), Web / Tablet / Desktop (Responsive Multi-Platform)
- **Academic Purpose:** University Semester-V Flutter Project, Practical Demonstration, Technical Viva & Project Evaluation

---

## 1. Executive Summary & Project Overview

**Memento** is an offline-first, privacy-respecting personal knowledge management and productivity application inspired by the "Second Brain" concept pioneered by Tiago Forte. The application synthesizes multiple core workflows:

1. **Projects Workspace:** Goal-oriented initiatives with automatic task-derived progress tracking and priority management.
2. **Tasks & Scheduling:** Granular, actionable items supporting project associations or standalone operation, due dates, priority tiers, and overdue detection.
3. **Knowledge Base (Notes):** Rich markdown notes supporting tagging, categorization, pinned status, and relational linking to active projects.
4. **Goals & Targets:** Measurable target metrics with real progress tracking and completion thresholds.
5. **Calendar & Agenda:** Interactive monthly calendar view with unified daily schedules showing scheduled events alongside task deadlines.
6. **Documents & Attachments:** File metadata management with native file picker integration.
7. **Daily Journal:** Daily reflection and mindfulness logging with date filtering and emotional mood categorization.
8. **Productivity Analytics:** Real-time data visualization with charts displaying completion ratios, priority distribution, and project health metrics.
9. **Explore & REST API Demonstration:** Live external REST API feed consuming JSON data via Dio, with offline caching and direct conversion into user notes.
10. **Authentication & Profile:** Firebase Authentication with secure local persistence and user boundary isolation.

---

## 2. Problem Statement & Objectives

### Problem Statement
Modern students and knowledge workers frequently juggle fragmented tools: note apps, task checklists, calendar schedules, and habit trackers. This fragmentation leads to cognitive overload, context switching, and lost notes. Most existing solutions either require continuous internet connectivity or lock user data into proprietary cloud silos.

### Objectives
- Deliver a unified, responsive application consolidating projects, tasks, knowledge notes, goals, calendar, documents, and journals.
- Provide full offline functionality with robust SQLite local persistence and versioned schema migrations.
- Securely integrate cloud identity via Firebase Authentication and Firestore profile storage.
- Fulfill university syllabus standards including state management (Riverpod), navigation (GoRouter), local databases (SQLite), network I/O (Dio), responsive UI (Material 3), and automated testing.

---

## 3. Technology Stack & Technical Justification

| Layer / Component | Technology | Technical Justification |
| :--- | :--- | :--- |
| **Framework** | Flutter 3.x / Dart 3.x | Single codebase providing native performance across Android, Tablet, Web, and Desktop. |
| **Design System** | Material 3 (M3) | Adheres to modern accessibility standards with dynamic theming and responsive layouts. |
| **State Management** | Flutter Riverpod 3 | Compile-safe, testable dependency injection and reactive state notification without `BuildContext` coupling. |
| **Routing & Navigation** | GoRouter 18 | Declarative URL-based routing with deep-link support, shell routes, and auth redirection guards. |
| **Local Relational DB** | SQLite (`sqflite`) | ACID-compliant relational storage supporting versioned migrations and foreign key constraints. |
| **Cloud Authentication** | Firebase Auth | Industry-standard identity provider supporting email/password, verification workflows, and Google Sign-In. |
| **Cloud Database** | Cloud Firestore | NoSQL document database for cross-device user profile synchronization. |
| **HTTP Client** | Dio 5 | Interceptor-capable HTTP client with robust timeouts, headers, and typed JSON deserialization. |
| **Interactive Calendar** | `table_calendar` | Customizable monthly calendar grid with multi-event indicators and custom builders. |
| **Charts & Visualization** | `fl_chart` | Smooth canvas-rendered pie charts, bar charts, and indicators. |
| **Local Storage / Prefs** | `shared_preferences` | Lightweight key-value store for app settings (e.g., ThemeMode selection). |
| **Notifications** | `flutter_local_notifications` | Cross-platform local notification scheduling for reminders and alerts. |

---

## 4. Software Architecture & Clean Architecture

Memento adheres to **Clean Architecture** organized with a **Feature-First** directory structure:

```
lib/
├── core/                       # Shared infrastructure & utilities
│   ├── database/               # DatabaseHelper singleton
│   ├── layout/                 # Responsive shells (Mobile, Tablet, Desktop)
│   ├── network/                # Centralized Dio HTTP client
│   ├── router/                 # GoRouter route table and redirect logic
│   ├── services/               # Notification and Biometric services
│   ├── storage/                # Native SQLite and Web storage adapters
│   └── theme/                  # Material 3 color palettes and ThemeMode provider
└── features/                   # Independent vertical slices
    ├── analytics/              # Productivity metrics and charts
    ├── auth/                   # Authentication, registration, password reset
    ├── calendar/               # Schedule and calendar event management
    ├── dashboard/              # Home view with quick-capture and summaries
    ├── documents/              # File picker and document metadata
    ├── explore/                # REST API quotes feed integration
    ├── goals/                  # Goals and target progress tracking
    ├── journal/                # Daily reflections and mood logging
    ├── notes/                  # Markdown knowledge base
    ├── profile/                # User account settings and appearance
    ├── projects/               # Projects workspace management
    ├── search/                 # Unified cross-module search
    └── tasks/                  # Task creation, filters, and priority
```

### Layer Responsibilities

```mermaid
graph TD
    UI[Presentation Layer: Screens & Widgets] --> Providers[Riverpod Notifiers]
    Providers --> Repo[Repository Layer]
    Repo --> LocalDS[Local Data Source: SQLite / SharedPreferences]
    Repo --> RemoteDS[Remote Data Source: Firebase / Dio REST API]
```

1. **Domain Layer:** Pure Dart entities and abstract repository contracts. Free of UI and framework dependencies.
2. **Data Layer:** Repository implementations and local/remote data sources handling SQLite queries, JSON serialization, and Dio requests.
3. **Presentation Layer:** Riverpod `AsyncNotifier` and `Notifier` controllers driving reactive Material 3 widgets with distinct Loading, Error, Empty, and Data states.

---

## 5. Database Schema & Versioned Migrations

The local database (`memento.db`) implements versioned migrations ensuring backwards compatibility and data preservation.

### Migration History
- **Version 1:** Initial `projects` and `tasks` tables with `ON DELETE CASCADE`.
- **Version 2:** Migration updating `tasks` to use `ON DELETE SET NULL` on `projectId`, ensuring project deletion preserves tasks as standalone records.
- **Version 3:** Migration adding `goals`, `events`, `documents`, and `journal_entries` tables, verified without data loss for existing users.

### Relational Schema Diagram

```mermaid
erDiagram
    PROJECTS ||--o{ TASKS : "has"
    PROJECTS ||--o{ NOTES : "organizes"
    LOCAL_USERS ||--o{ PROJECTS : "owns"
    LOCAL_USERS ||--o{ TASKS : "owns"
    LOCAL_USERS ||--o{ NOTES : "owns"
    LOCAL_USERS ||--o{ GOALS : "owns"
    LOCAL_USERS ||--o{ EVENTS : "owns"
    LOCAL_USERS ||--o{ DOCUMENTS : "owns"
    LOCAL_USERS ||--o{ JOURNAL_ENTRIES : "owns"

    PROJECTS {
        string id PK
        string name
        string description
        string category
        string priority
        int startDate
        int deadline
        real progress
        int createdAt
        int updatedAt
        string userId
    }

    TASKS {
        string id PK
        string projectId FK "Nullable, ON DELETE SET NULL"
        string title
        string description
        string priority
        string status
        int dueDate
        int createdAt
        int updatedAt
        string userId
    }

    NOTES {
        string id PK
        string projectId FK "Nullable, ON DELETE SET NULL"
        string title
        string content
        string category
        string tags
        int pinned
        int createdAt
        int updatedAt
        string userId
    }

    GOALS {
        string id PK
        string title
        string description
        real targetValue
        real currentValue
        string unit
        int startDate
        int deadline
        string status
        int createdAt
        int updatedAt
        string userId
    }

    EVENTS {
        string id PK
        string title
        string description
        int startTime
        int endTime
        int isAllDay
        string location
        string taskId FK "Nullable"
        int createdAt
        int updatedAt
        string userId
    }

    DOCUMENTS {
        string id PK
        string name
        string path
        string fileType
        int fileSize
        int createdAt
        int updatedAt
        string userId
    }

    JOURNAL_ENTRIES {
        string id PK
        string title
        string content
        int date
        string mood
        int createdAt
        int updatedAt
        string userId
    }
```

---

## 6. Detailed Feature Implementations

### A. Projects & Task Integration
- Projects compute their completion percentage dynamically based on underlying task statuses: `progress = completedTasks / totalTasks`.
- Standalone tasks are supported with `projectId == null`.
- Project deletion preserves tasks, cleanly updating their foreign key to `NULL` in SQLite and reloading state in Riverpod.

### B. Knowledge Base (Notes)
- Notes support Markdown rendering with headers, lists, code blocks, and blockquotes.
- Preserves `projectId`, `category`, and `tags` across updates.
- Notes can be pinned to remain at the top of the collection.

### C. Goals & Milestone Tracking
- Enables numeric tracking of targets (e.g., "Complete 100 pages", "Target 85% score").
- Calculates progress percentage with automatic threshold completion and zero-division protection.

### D. Calendar & Scheduling
- Integrated agenda viewing using `table_calendar`.
- Combines scheduled events and tasks due on any selected day.
- Supports all-day flags, start times, end times, and locations.

### E. Document Management
- Direct file selection using `FilePicker.pickFile()`.
- Captures file size, extension, native path, and timestamp.
- Custom detail modal for file inspectability.

### F. Daily Journal & Reflections
- Mindset and productivity reflection logs tied to calendar dates.
- Emotional mood tags with curated color accents (Productive, Grateful, Focused, Calm, Reflective, Challenging).
- Full text search and date filtering.

### G. Productivity Analytics
- Computes overall project completion rate, total tasks, overdue task count, and priority distribution.
- Interactive Pie Chart for status ratio and Bar Chart for priority breakdown via `fl_chart`.

### H. REST API & External Feeds
- Consumes remote JSON from `https://dummyjson.com/quotes` via `Dio`.
- Typed Dart deserialization (`Quote.fromJson`).
- Actionable UI with copy-to-clipboard and 1-tap conversion from quote to Memento note.

---

## 7. Automated Testing & Verification Evidence

The test suite covers database migrations, domain logic, integration flows, and JSON parsing.

| Test File | Focus Area | Result |
| :--- | :--- | :--- |
| `test/database_migration_test.dart` | SQLite v1->v2 migration (`ON DELETE SET NULL`) & v2->v3 migration (new tables, data survival) | **PASSED (2/2)** |
| `test/project_task_integration_test.dart` | Project-Task relationships, progress calculations, overdue detection | **PASSED (6/6)** |
| `test/features/goals/domain/goal_test.dart` | Progress calculations, clamping, zero-division resilience, serialization | **PASSED (4/4)** |
| `test/features/calendar/domain/calendar_event_test.dart` | Serialization and all-day flag mapping | **PASSED (2/2)** |
| `test/features/explore/domain/quote_test.dart` | REST API JSON parsing and missing/null fallback handling | **PASSED (2/2)** |
| `test/features/analytics/domain/analytics_test.dart` | Metrics calculation and empty dataset safety | **PASSED (2/2)** |
| `test/features/notes/data/note_repository_test.dart` | Note metadata preservation (projectId, category, tags) on update | **PASSED (1/1)** |

**Total Tests:** 19/19 passing (100% pass rate).  
**Static Analysis:** `flutter analyze` produces **0 issues** across the entire workspace.

---

## 8. Conclusion & Future Scope

The Memento application satisfies and exceeds the requirements for the Semester-V university practical examination:
- High code quality with Clean Architecture and zero analyzer defects.
- Genuine multi-table SQLite relational database with backward-compatible migrations.
- Working Firebase Authentication and Cloud Firestore profile synchronization.
- Real REST API integration via Dio with error recovery.
- Beautiful, accessible Material 3 user interface responsive across mobile, tablet, and desktop viewports.
