# Memento — Performance & Reliability Report

- **Startup**: `Firebase.initializeApp()` and `SharedPreferences.getInstance()` run before `runApp()`; notification initialization and reminder sync run post-frame (`WidgetsBinding.instance.addPostFrameCallback`) so they do not block first frame render.
- **Local Persistence**: `sqflite` operations run asynchronously off the UI thread.
- **Notification Deduplication**: Deterministic 31-bit notification IDs prevent duplicate scheduled reminders, and in-memory sets prevent repeated completion/overdue notifications per session.
- **Offline Behavior**: All core productivity modules (Tasks, Projects, Goals, Notes, Journal, Calendar, Focus, Analytics) operate 100% offline via local SQLite.
