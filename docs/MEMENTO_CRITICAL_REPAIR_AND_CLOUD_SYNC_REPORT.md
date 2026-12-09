# Memento — Critical Repair & Cloud Sync Report

## 1. Google Sign-In (`ApiException: 10`)
- **Root Cause**: `ApiException: 10` (`DEVELOPER_ERROR`) occurs when the SHA-1 fingerprint of the Android signing keystore used to build the APK does not match the Android OAuth client registered in Firebase Console (`memento-2927a`, `com.memento.memento`, `android/app/google-services.json` currently has `certificate_hash: 15eaad9d427ea7ed7768161253d1b7354b30cd10`).
- **Required Manual Firebase Console Actions**:
  1. Run `.\gradlew signingReport` inside `android/` (or `keytool -list -v -keystore %USERPROFILE%\.android\debug.keystore -alias androiddebugkey -storepass android -keypass android`) to get the exact `SHA-1` and `SHA-256`.
  2. Open Firebase Console -> `memento-2927a` -> Project Settings -> Your apps -> `com.memento.memento` -> **Add fingerprint** for both SHA-1 and SHA-256.
  3. Enable **Google** under Authentication -> Sign-in method.
  4. Re-download `google-services.json` into `android/app/google-services.json`.
- **Status**: **BLOCKED** (requires manual Firebase Console SHA-1 registration & physical Moto G64 5G verification).

## 2. Offline-First Cloud Synchronization & Firestore Rules
- **SQLite Persistence**: Verified `NativeStorageAdapter` uses `getApplicationDocumentsDirectory()/memento.db` (persistent) with `[DB_DIAGNOSTIC]` logging.
- **Firestore Security Rules**: Created `firestore.rules` enforcing `request.auth != null && request.auth.uid == uid` and `ownerUid == uid` across `users/{uid}/{collection}/{docId}`.
- **Sync Engine (Outbox + Upload/Download + Conflict Resolution)**: **NOT IMPLEMENTED** in this pass (requires Firestore database creation in Firebase Console and two-device verification).

## 3. New Note Page Overflow & Responsive Layout
- **Root Cause**: `NoteEditorScreen` (`lib/features/notes/presentation/screens/note_editor_screen.dart`) had a `DropdownButtonFormField` without `isExpanded: true`, `'No Workspace'` without `TextOverflow.ellipsis`, and a rigid `Column` + `expands: true` `TextFormField` that overflowed vertically when the keyboard opened.
- **Fix**: Wrapped body in `SafeArea` + `LayoutBuilder` + `SingleChildScrollView` (with `viewInsets.bottom` padding) + `ConstrainedBox` + `IntrinsicHeight`, added `isExpanded: true` and `TextOverflow.ellipsis`, and switched content editor to `minLines: 8, maxLines: null`.
- **Status**: **PASS** (verified via `flutter analyze` & `flutter test`).

## 4. Notification Mass-Scheduling Bug
- **Root Cause**: `ReminderSchedulerService._notifiedOverdueTaskIds` was in-memory only. Every app restart / notification tap called `syncAllTaskReminders()`, which saw `_notifiedOverdueTaskIds` empty and immediately fired `showNotification()` for every overdue task in SQLite.
- **Fix**: Persisted `_notifiedOverdueTaskIds` in `SharedPreferences` (`notified_overdue_task_ids`) in `lib/features/notifications/data/services/reminder_scheduler_service.dart`.
- **Status**: **PASS** (verified via `flutter analyze` & `flutter test`; physical Android 15 hardware test pending).

## 5. Verification Results
- `flutter analyze`: **PASS**
- `flutter test`: **PASS**
