# Memento — System Architecture

## Layered Architecture
Memento follows a feature-first Clean Architecture:
- **Presentation Layer**: Screens, Widgets, Riverpod `Notifier` / `AsyncNotifier` providers.
- **Domain Layer**: Freezed entities (`AppTask`, `Project`, `Goal`, `Note`, `JournalEntry`, `FocusSession`, `NotificationPreferences`), repository interfaces, and domain services (`TaskDueDateUtils`, `FocusAnalyticsService`, `GoalAgentService`).
- **Data Layer**: Repository implementations, `sqflite` local data sources (`DatabaseHelper.instance`), `SharedPreferences` storage, and Firebase Auth / `GoogleSignIn` remote data sources.

```mermaid
flowchart TD
    UI["Flutter UI Screens & Widgets"] --> RP["Riverpod Notifiers / Providers"]
    RP --> REPO["Repositories"]
    REPO --> SQLITE["SQLite (DatabaseHelper / sqflite)"]
    REPO --> PREFS["SharedPreferences"]
    REPO --> FBAUTH["Firebase Auth & Google Sign-In"]
    RP --> NOTIF["ReminderSchedulerService"]
    NOTIF --> LOCALNOTIF["flutter_local_notifications"]
    RP --> AI["GoalAgentService (firebase_ai)"]
    AI --> SQLITE
```
