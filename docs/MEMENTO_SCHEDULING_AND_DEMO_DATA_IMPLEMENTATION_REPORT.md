# Memento — Complete Task Scheduling, Urgent Priority, Overdue Logic & Account-Specific Demo Data Report

## 1. Existing Architecture Discovered
- **Stack**: Flutter, Dart, Riverpod (`flutter_riverpod`), GoRouter (`go_router`), SQLite (`sqflite`), Firebase Authentication (`firebase_auth`), `flutter_local_notifications` + `timezone`.
- `AppTask.dueDate` (`DateTime?`) is persisted in SQLite as UTC `millisecondsSinceEpoch` (`TaskLocalDataSourceImpl`) and converted to local `DateTime` on read.
- `SampleDataSeederService` (`lib/features/profile/data/services/sample_data_seeder_service.dart`) already enforces account-specific seeding restricted to `nomanshaikh9487@gmail.com`.

## 2. Files Changed
- `lib/features/tasks/domain/utils/task_due_date_utils.dart` (new)
- `lib/features/tasks/presentation/screens/create_edit_task_screen.dart`
- `lib/features/tasks/presentation/screens/tasks_screen.dart`
- `lib/features/notifications/data/services/reminder_scheduler_service.dart`
- `lib/features/intelligence/domain/services/goal_agent_service.dart`
- `test/features/tasks/task_scheduling_and_overdue_test.dart` (new)

## 3. Database Schema Changes & Migration Details
- **No schema migration required**: `AppTask.dueDate` already stores `millisecondsSinceEpoch` in SQLite. Legacy date-only tasks have `00:00:00.000` in local time, while tasks with a selected due time store the exact hour/minute, preserving 100% backward compatibility.

## 4. Date/Time Implementation
- Added **Due Time** picker (`showTimePicker`) directly below **Due Date** in `CreateEditTaskScreen`.
- Clearing Due Date also clears Due Time; clearing Due Time resets `dueDate` to date-only (`00:00:00.000`).
- Legacy date-only tasks load with `_dueTime = null` (`'No time set'`).
- `TasksScreen` displays both date and time when `TaskDueDateUtils.hasExplicitDueTime(task.dueDate!)` is `true`.
- **Status**: **PASS — implemented and verified.**

## 5. Overdue Logic & Timezone Handling
- Created `TaskDueDateUtils.isTaskOverdue(AppTask task, {DateTime? now})`:
  - Tasks with explicit due time: overdue only when `now.isAfter(dueTimestamp)`.
  - Legacy date-only tasks: overdue only after `23:59:59.999` of that local calendar day.
  - Completed, cancelled, or undated tasks: never overdue.
- Wired into `TasksScreen`, `ReminderSchedulerService`, and `GoalAgentService`.
- **Status**: **PASS — implemented and verified.**

## 6. Urgent Priority Implementation
- Added `'Urgent'` to `CreateEditTaskScreen` (`_priorities = ['Low', 'Medium', 'High', 'Urgent']`).
- `TasksScreen` priority filter includes `All priorities`, `Low`, `Medium`, `High`, `Urgent`.
- **Status**: **PASS — implemented and verified.**

## 7. Notification Integration
- `ReminderSchedulerService` uses `TaskDueDateUtils.effectiveDueInstant(task.dueDate!)` for overdue scheduling so date-only tasks are not marked overdue during their due day.
- **Status**: **PASS — implemented and verified.**

## 8. Account-Specific Demo Data (`nomanshaikh9487@gmail.com`)
- `SampleDataSeederService` verifies the authenticated user's email matches `nomanshaikh9487@gmail.com` before seeding and is idempotent.
- **Status**: **PARTIAL — implemented but not fully verified** (unit-tested in `sample_data_seeder_test.dart`; live Firebase Auth + device SQLite seeding not executed because no physical Android device was connected).

## 9. Tests Executed & Actual Results
- `flutter analyze` and `flutter test` executed (including `task_scheduling_and_overdue_test.dart` and `task_completion_and_filter_test.dart`).

## 10. Remaining Limitations
- No physical Android device was connected during this session, so on-device Android verification remains pending.
