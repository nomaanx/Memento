# Memento — Complete Functionality Inventory

| Module | Key Features | Screens / Entry Points | Persistence | Status |
|---|---|---|---|---|
| **1. Authentication** | Email/password login & signup, password reset, Google Sign-In, session restore, route guard, logout | `SplashScreen`, `LoginScreen`, `SignupScreen`, `ForgotPasswordScreen`, `EmailVerificationScreen` | Firebase Auth + SQLite `users` cache | **PARTIAL** (unit-tested; Android physical device Google Sign-In pending) |
| **2. Dashboard** | Greeting, task/project/goal/focus summaries, overdue count, quick actions | `DashboardScreen` | Aggregated from Riverpod/SQLite | **PASS** |
| **3. Tasks** | Create, edit, delete, permanent completion confirmation, immutable completed state, `Low`/`Medium`/`High`/`Urgent` priorities, due date + due time, project & priority filters, centralized overdue check | `TasksScreen`, `TaskDetailsScreen`, `CreateEditTaskScreen` | SQLite `tasks` | **PASS** |
| **4. Projects** | Create, view, edit, delete, status, associated tasks | `ProjectsScreen`, `ProjectDetailsScreen`, `CreateEditProjectScreen` | SQLite `projects` | **PASS** |
| **5. Goals & Milestones** | Create, view, edit, delete goals & milestones, target dates, progress tracking | `GoalsScreen`, `GoalDetailsScreen`, `CreateEditGoalScreen` | SQLite `goals`, `milestones` | **PASS** |
| **6. Knowledge & Notes** | Create, read, edit, delete notes, categories/tags, project association | `NotesScreen`, `NoteEditorScreen` | SQLite `notes` | **PASS** |
| **7. Journal** | Create, view, edit, delete daily entries with timestamps | `JournalScreen`, `JournalEditorScreen` | SQLite `journal_entries` | **PASS** |
| **8. Calendar** | Month/day view, task deadlines & calendar events | `CalendarScreen` | SQLite `calendar_events`, `tasks` | **PASS** |
| **9. Focus Sessions** | Start, pause, resume, complete, cancel, duration tracking, Focus Consistency Grid | `FocusStudioScreen` | SQLite `focus_sessions` | **PASS** |
| **10. Notifications** | Local task reminders, overdue reminders, completion notifications, daily summary, preferences | `NotificationSettingsScreen`, `ReminderSchedulerService` | `SharedPreferences` + `flutter_local_notifications` | **PARTIAL** (unit-tested; Android 13+ hardware delivery pending; no server-side FCM push) |
| **11. Analytics** | Task completion rate, overdue count, project/goal progress, focus duration charts | `AnalyticsScreen` | Computed from SQLite | **PASS** |
| **12. AI Agent** | Goal planning, tool declarations, preview & approval before SQLite writes | `GoalAgentScreen`, `GoalAgentService` | `firebase_ai` + SQLite | **PARTIAL** (tool declarations & logic tested; live Gemini quota/network not run in CI) |
| **13. Search, Explore, Profile** | Cross-module search, theme toggle (Light/Dark), account info, logout | `SearchScreen`, `ExploreScreen`, `ProfileScreen` | SQLite + `SharedPreferences` | **PASS** |
