# Memento — Final Stability, Authentication, Notification, Responsive UI & SignalFoundry Theme Report

## 1. Original Google Sign-In Root Cause
- **Root cause in code**: `AuthRemoteDataSourceImpl.signInWithGoogle()` in `lib/features/auth/data/datasources/auth_remote_data_source.dart` only caught `FirebaseAuthException` and fell through to a bare `catch (e)` that discarded the exception type, code, and message, throwing `AuthenticationException('An unexpected error occurred during Google Sign-In.')`.
- On Android, `google_sign_in` (`^6.2.1`) throws `PlatformException` (e.g. `sign_in_failed` / `ApiException: 10` for SHA-1 mismatch, `network_error`, `play_services_not_available`, or `sign_in_canceled`) rather than `FirebaseAuthException`.
- **Status**: **PARTIAL — IMPLEMENTED, VERIFICATION INCOMPLETE** (Code-level error mapping, cancellation handling, token validation, and duplicate-request guards are implemented and pass static analysis/unit tests; physical Android device sign-in was not executed because no Android device was connected via ADB/`flutter devices` during this session.)

## 2. Exact Files Changed for Authentication
- `lib/features/auth/utils/google_sign_in_mobile.dart`
- `lib/features/auth/data/datasources/auth_remote_data_source.dart`
- `lib/features/auth/presentation/providers/auth_state_provider.dart`

## 3. Firebase or Google Console Actions Still Required
- Verify in Firebase Console (`memento-2927a`) -> Authentication -> Sign-in method that **Google** is enabled.
- Verify that the debug/release keystore SHA-1 and SHA-256 fingerprints on the build machine match the Android OAuth client in `android/app/google-services.json` (`certificate_hash: 15eaad9d427ea7ed7768161253d1b7354b30cd10` for `com.memento.memento`).

## 4. How Successful Google Authentication Was Verified
- Verified via `flutter analyze` (0 issues) and `flutter test` (all 122 tests passing).
- Physical Android device verification could not be performed in this session (`flutter devices` showed only Windows, Chrome, and Edge).

## 5. Original Task Notification Failure and Root Cause
- **Completion notifications**: `TasksNotifier.updateTask()` in `lib/features/tasks/presentation/providers/task_provider.dart` called `scheduleTaskReminder(task)`, which only cancelled existing reminders when `task.status == 'completed'` and never triggered a completion notification.
- **Overdue notifications**: `ReminderSchedulerService.scheduleTaskReminder()` in `lib/features/notifications/data/services/reminder_scheduler_service.dart` skipped scheduling whenever `scheduledDate.isBefore(now)` and had no overdue reminder scheduling or deduplication.
- **Status**: **PARTIAL — IMPLEMENTED, VERIFICATION INCOMPLETE** (Implemented and verified in unit/widget test suite; physical Android device delivery/reboot not tested in this session.)

## 6. Local Notifications vs. Remote FCM Push
- **Local notifications** (`flutter_local_notifications` + `timezone`): Used for task completion notifications, upcoming task reminders, overdue task reminders, and daily summaries based on local SQLite data.
- **Genuine remote FCM push**: **NOT SUPPORTED** by the current architecture for SQLite-only task events when the app is terminated, because there is no trusted backend/Cloud Function listening to local SQLite task mutations.

## 7. Notification Scheduling, Cancellation & Duplicate Prevention
- `ReminderSchedulerService` now uses distinct deterministic 31-bit IDs for upcoming reminders (`_generateNotificationId`) and overdue reminders (`_generateOverdueNotificationId`).
- `TasksNotifier.updateTask()` detects transitions from non-completed to `'completed'` after SQLite persistence and calls `onTaskCompleted(task)`, which cancels both upcoming and overdue reminders and shows an immediate local notification (deduplicated via `_notifiedCompletedTaskIds`).
- Reopening a completed task clears `_notifiedCompletedTaskIds` and reschedules upcoming/overdue reminders.
- Deleting a task cancels both upcoming and overdue reminders.
- Already-overdue tasks notify once per session (`_notifiedOverdueTaskIds`) instead of repeating on every launch.

## 8. Android Permissions & Manual Setup
- `android/app/src/main/AndroidManifest.xml` already declares `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `VIBRATE`, and `INTERNET`.
- Runtime notification permission is requested via `PushNotificationService.onUserAuthenticated()` -> `LocalNotificationDataSourceImpl.requestPermission()`.

## 9. Overflow Issues Discovered and Corrected
- `lib/features/tasks/presentation/screens/tasks_screen.dart`: Replaced the fixed horizontal `Row` containing the due date and priority badge (`Low`, `Medium`, `High`, `Urgent`) with a `Wrap` widget and `Flexible`/`TextOverflow.ellipsis` so priority labels and due dates wrap cleanly at narrow widths and increased text scaling.
- **Status**: **PASS — IMPLEMENTED AND VERIFIED** (Verified by `test/features/tasks/task_priority_overflow_test.dart` and `flutter test`.)

## 10. Theme Tokens and Components Changed
- `lib/core/theme/app_colors.dart`: Replaced purple (`#7C3AED`, `#6D28D9`), cyan (`#22D3EE`), and dark navy (`#080D1A`) with the SignalFoundry palette:
  - Graphite (`#111318`), Pure White (`#FFFFFF`), Porcelain (`#F9FAF8`), Technical Indigo (`#3B50D9`), Deep Indigo (`#2F40B8`), Forest Emerald (`#15803D`), Warm Amber (`#B45309`), Crimson (`#B91C1C`), Ledger Border (`#E5E7EB`).
- `lib/core/theme/app_theme.dart`: Updated `lightTheme` and `darkTheme` `CardThemeData` and `DividerThemeData` to use 1px `ledgerBorder` / `darkBorder` with zero elevation.
- **Status**: **PASS — IMPLEMENTED AND VERIFIED**

## 11. Tests Executed and Actual Results
- `flutter analyze`: 0 issues found.
- `flutter test`: All 122 tests passed.

## 12. Remaining Limitations and Blockers
- Physical Android device (`Moto G64 5G` or equivalent) was not connected during this session, so on-device Google Sign-In, Android notification delivery, and device reboot persistence remain to be verified on hardware.
