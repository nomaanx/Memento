# Memento — Feature Verification Matrix

| Module | Functionality | Implementation Location | Test Method | Result | Evidence |
|---|---|---|---|---|---|
| **Auth** | Route guard & redirects | `lib/core/router/app_router.dart` | Unit tests | **PASS** | `app_router_auth_guard_test.dart` |
| **Auth** | Email/password & profile sync | `lib/features/auth/data/repositories/auth_repository_impl.dart` | Unit tests | **PASS** | `auth_flow_test.dart` |
| **Auth** | Google Sign-In on Android | `lib/features/auth/utils/google_sign_in_mobile.dart` | Static + error mapping | **PARTIAL** | `flutter analyze`; physical Android device not connected |
| **Tasks** | Create/Edit with Due Date + Due Time | `lib/features/tasks/presentation/screens/create_edit_task_screen.dart` | Widget test | **PASS** | `task_scheduling_and_overdue_test.dart` |
| **Tasks** | Urgent priority & Priority Filter | `lib/features/tasks/presentation/screens/tasks_screen.dart` | Widget test | **PASS** | `task_completion_and_filter_test.dart` |
| **Tasks** | Completion confirmation & immutability | `lib/features/tasks/presentation/widgets/complete_task_dialog.dart`, `task_repository_impl.dart` | Unit + Widget tests | **PASS** | `task_completion_and_filter_test.dart` |
| **Tasks** | Centralized overdue logic | `lib/features/tasks/domain/utils/task_due_date_utils.dart` | Unit tests | **PASS** | `task_scheduling_and_overdue_test.dart` |
| **Projects** | Project CRUD & entity | `lib/features/projects/` | Unit tests | **PASS** | `project_test.dart` |
| **Focus** | Focus Studio & Analytics | `lib/features/focus/`, `focus_analytics_service.dart` | Unit + Widget tests | **PASS** | `focus_studio_screen_test.dart`, `focus_analytics_test.dart` |
| **Notifications** | Local reminders, completion, overdue, daily summary | `lib/features/notifications/data/services/reminder_scheduler_service.dart` | Unit tests | **PASS** | `notification_test.dart` |
| **Notifications** | Remote FCM push for SQLite tasks | `lib/features/notifications/data/services/push_notification_service.dart` | Architecture audit | **NOT IMPLEMENTED** | No backend/Cloud Function triggers FCM for local SQLite writes |
| **Analytics** | Productivity metrics | `lib/features/analytics/` | Unit tests | **PASS** | `productivity_analysis_test.dart` |
| **AI Agent** | Tool declarations & Goal Agent | `lib/features/intelligence/` | Unit tests | **PARTIAL** | `tool_declaration_test.dart`, `gemini_live_test.dart` |
