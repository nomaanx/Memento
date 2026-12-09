# Memento — Bugs & Recommended Fixes

## Resolved During Recent Passes
1. **Google Sign-In generic error**: Fixed `PlatformException` swallowing in `AuthRemoteDataSourceImpl.signInWithGoogle()`.
2. **Task completion & overdue notifications**: Added `onTaskCompleted()` and overdue reminder scheduling in `ReminderSchedulerService`.
3. **Priority filter missing `Urgent` & case sensitivity**: Fixed in `TasksScreen`.
4. **Task completion confirmation & immutability**: Added `CompleteTaskDialog` and `TaskRepositoryImpl` `Completed -> Pending` rejection.
5. **Due Time & centralized overdue logic**: Added Due Time picker in `CreateEditTaskScreen` and `TaskDueDateUtils.isTaskOverdue()`.

## Remaining Items
- **Physical Android verification**: Verify Google Sign-In SHA-1/OAuth and Android 13+ notification delivery on physical hardware.
- **Release signing**: Replace debug signing in `android/app/build.gradle.kts` before production release.
- **Remote FCM push**: Not supported for local SQLite tasks without a backend/Cloud Function.
