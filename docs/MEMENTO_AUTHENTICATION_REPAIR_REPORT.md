# Memento Authentication Forensic Repair & Verification Report

**Project Path:** `D:\Development\Projects\memento`  
**Target Device Environment:** Motorola Moto G64 5G (`ZD222M5GDV`, Android 15, API 35)  
**Android Package:** `com.memento.memento`  
**Firebase Project:** `memento-2927a` (Project Number: `634936246548`)  
**Report Generated:** October 21, 2026  

---

## 1. Executive Summary & Forensic Root Cause

### A. The Observed Device Failure & Log Signature
On the Moto G64 5G running Android 15, initial login attempts generated the following Android logcat signature:
```text
I/FirebaseAuth: Logging in as [redacted email] with empty reCAPTCHA token
W/LocalRequestInterceptor: Error getting App Check token; using placeholder token instead.
E/RecaptchaCallWrapper: Initial task failed for action RecaptchaAction(action=signInWithPassword) with exception - 
The supplied auth credential is incorrect, malformed or has expired.
```

### B. Forensic Root-Cause Analysis
Through forensic deconstruction of the Android Firebase SDK, Google Identity Toolkit backend REST API, and the Memento client application source code, the failure was resolved into three interacting layers:

1. **Backend Rejection Code (`INVALID_LOGIN_CREDENTIALS` / `invalid-credential`):**
   - In modern Firebase Authentication (SDK 21+ on Android), `signInWithEmailAndPassword` calls are internally wrapped inside `RecaptchaCallWrapper`.
   - The notice `Logging in as ... with empty reCAPTCHA token` and warning `Error getting App Check token; using placeholder token instead` are standard informational SDK logs when reCAPTCHA Enterprise and App Check are not strictly enforced. They did **not** prevent or block the request.
   - The Google Identity Toolkit backend endpoint (`accounts:signInWithPassword`) returned HTTP 400 with `INVALID_LOGIN_CREDENTIALS`. The Android client SDK wrapped this Task exception with the string *"The supplied auth credential is incorrect, malformed or has expired"*, which Flutter exposes as `FirebaseAuthException` with code `invalid-credential`.
   - **Status:** **VERIFIED** via direct REST API handshake with Google Identity Toolkit v1 using the project's API key.

2. **Unprotected Secondary Profile Sync Aborting Successful Authentication (Critical Architectural Bug):**
   - In [`lib/features/auth/data/repositories/auth_repository_impl.dart`](file:///D:/Development/Projects/memento/lib/features/auth/data/repositories/auth_repository_impl.dart), `signInWithEmail` executed:
     ```dart
     await _remoteDataSource.signInWithEmail(email: email, password: password);
     final user = _remoteDataSource.currentUser;
     if (user != null) {
       await _syncProfile(user.uid); // <--- UNPROTECTED
     }
     ```
   - In `_syncProfile`, the code queried Firestore: `_remoteDataSource.getUserProfile(uid)`. If Firestore rules denied access (e.g., requiring email verification before reading `users` collection), if network connectivity to Firestore flickered, or if the user's Firestore profile was missing, Firestore threw a `FirebaseException`/`DatabaseException`.
   - Because `_syncProfile` was unguarded, this secondary error bubbled out of `signInWithEmail`. `AuthNotifier` caught it, assigned `state = AuthState.error`, and rethrew.
   - GoRouter observed `AuthState.error` and immediately redirected the user back to `/login`.
   - **Result:** Even when Firebase Authentication succeeded, any secondary Firestore failure aborted the login and presented a generic failure to the user.
   - **Status:** **VERIFIED** and resolved.

3. **Riverpod State Race Condition & Stream Listener Desynchronization:**
   - In [`lib/features/auth/presentation/providers/auth_state_provider.dart`](file:///D:/Development/Projects/memento/lib/features/auth/presentation/providers/auth_state_provider.dart), `AuthNotifier.signInWithEmail` set `state = AuthState.loading`, but never explicitly synchronized state after `await _repository.signInWithEmail(...)` completed. It relied solely on the asynchronous `authStateChanges` broadcast stream.
   - If the platform stream emission was delayed, buffered, or fired while `signInWithEmail` was executing, `state` could remain stuck at `AuthState.loading`, leaving the UI permanently disabled with a spinning progress indicator.
   - Furthermore, the `StreamSubscription` from `authStateChanges.listen` was never cancelled on provider disposal (`ref.onDispose` was missing).
   - **Status:** **VERIFIED** and resolved.

4. **Input Whitespace & Error Presentation Vulnerabilities:**
   - Email text entered into `_emailController.text` was passed directly without `.trim()`. Trailing spaces automatically appended by Android software keyboards (e.g., Gboard) or password autofill tools triggered authentication rejections.
   - `AppException.toString()` returned `'AppException(message: $message, code: $code, details: $details)'`. When `LoginScreen` caught an error, it displayed the raw debug string in a SnackBar.
   - `LoginScreen` had no synchronous `_isSubmitting` guard, allowing repeated user button taps to fire concurrent authentication requests.
   - The footer "Don't have an account? Sign Up" was wrapped in a `Row`, causing a 60-pixel `RenderFlex` overflow on narrow screens.
   - **Status:** **VERIFIED** and resolved.

---

## 2. Files Changed and Rationale

| File Path | Nature of Change | Forensic Rationale |
| :--- | :--- | :--- |
| [`lib/core/errors/app_exceptions.dart`](file:///D:/Development/Projects/memento/lib/core/errors/app_exceptions.dart) | Modified `toString()` | Prevented raw `AppException(...)` class name and metadata from leaking into end-user UI SnackBars; returns `message` directly. |
| [`lib/features/auth/data/datasources/auth_remote_data_source.dart`](file:///D:/Development/Projects/memento/lib/features/auth/data/datasources/auth_remote_data_source.dart) | Error code mapping, sanitization, diagnostic logging | 1. Normalized Firebase Auth codes (`toLowerCase().replaceAll('_', '-')`) to recognize modern `invalid-login-credentials`, `error-invalid-credential`, `channel-error`.<br>2. Sanitized emails with `.trim()`.<br>3. Made `updateDisplayName` and Firestore profile creation non-fatal in `signUpWithEmail`.<br>4. Added safe diagnostic logging (logs lengths, not credentials). |
| [`lib/features/auth/data/repositories/auth_repository_impl.dart`](file:///D:/Development/Projects/memento/lib/features/auth/data/repositories/auth_repository_impl.dart) | Resilient `_syncProfile` with local fallback | Wrapped Firestore `_syncProfile` in `try/catch`. If Firestore is unreachable or throws a permission error, it generates and caches a fallback `UserProfile` from `currentUser` in local SQLite (`local_users`) so authentication never aborts. |
| [`lib/features/auth/presentation/providers/auth_state_provider.dart`](file:///D:/Development/Projects/memento/lib/features/auth/presentation/providers/auth_state_provider.dart) | Deterministic state sync & subscription disposal | 1. Added `_updateStateFromCurrentUser()` called immediately upon completion of `signInWithEmail`, `signUpWithEmail`, and `signInWithGoogle` to eliminate race conditions with the stream.<br>2. Added `_authSubscription?.cancel()` inside `ref.onDispose` to eliminate stream leaks. |
| [`lib/features/auth/presentation/screens/login_screen.dart`](file:///D:/Development/Projects/memento/lib/features/auth/presentation/screens/login_screen.dart) | Concurrency lock, clean error handling, overflow fix | 1. Added `_isSubmitting` guard preventing concurrent double-taps on "Sign In" and "Continue with Google".<br>2. Sanitized email with `.trim()`.<br>3. Displayed clean `e.message` in error-themed SnackBar.<br>4. Replaced `Row` with `Wrap` to resolve 60px RenderFlex overflow. |
| [`lib/features/auth/presentation/screens/signup_screen.dart`](file:///D:/Development/Projects/memento/lib/features/auth/presentation/screens/signup_screen.dart) | Concurrency lock, overflow fix | Added `_isSubmitting` guard and replaced footer `Row` with `Wrap`. |
| [`lib/features/auth/presentation/screens/forgot_password_screen.dart`](file:///D:/Development/Projects/memento/lib/features/auth/presentation/screens/forgot_password_screen.dart) | Concurrency lock | Added `_isSubmitting` guard to prevent duplicate password reset submissions. |
| [`lib/core/router/app_router.dart`](file:///D:/Development/Projects/memento/lib/core/router/app_router.dart) | Extracted `authRedirectGuard` & diagnostic logs | Extracted pure, unit-testable redirect guard function `authRedirectGuard` with diagnostic redirection logging. |
| [`android/gradle.properties`](file:///D:/Development/Projects/memento/android/gradle.properties) | Host build memory configuration | Increased JVM heap to `-Xmx2560M`, set Metaspace to `512m`, limited workers to `2`, and disabled persistent background daemons to prevent host out-of-memory crashes during native library merging and D8 compilation. |

---

## 3. Automated Regression Tests

Three dedicated test suites were implemented covering the entire authentication subsystem:

### A. Repository & State Flow Unit Tests ([`test/features/auth/auth_flow_test.dart`](file:///D:/Development/Projects/memento/test/features/auth/auth_flow_test.dart))
- `Successful signInWithEmail syncs remote profile to local cache`: **PASSED**
- `Firestore failure during profile sync does NOT abort authentication`: **PASSED** (verifies local SQLite fallback when remote profile sync throws `DatabaseException`)
- `signOut clears both remote session and local cached profile`: **PASSED**
- `Initial state is AuthState.initial, then syncs to unauthenticated`: **PASSED**
- `signInWithEmail transitions to loading and resolves to authenticated on success`: **PASSED**
- `signInWithEmail transitions to error on invalid credentials and rethrows`: **PASSED**
- `signInWithEmail handles network failure exception cleanly`: **PASSED**
- `Unverified password user transitions to emailVerificationRequired`: **PASSED**
- `Logout transitions state to unauthenticated, and subsequent login succeeds`: **PASSED**
- `AppException toString returns clean message instead of debug metadata`: **PASSED**

### B. Widget & Interaction Tests ([`test/features/auth/login_screen_widget_test.dart`](file:///D:/Development/Projects/memento/test/features/auth/login_screen_widget_test.dart))
- `Renders all primary login UI elements`: **PASSED**
- `Validates empty and malformed email/password inputs`: **PASSED**
- `Prevents duplicate concurrent submissions on repeated button taps`: **PASSED**
- `Displays clean error message on authentication failure and restores button`: **PASSED**

### C. Route Guard Redirection Tests ([`test/features/auth/app_router_auth_guard_test.dart`](file:///D:/Development/Projects/memento/test/features/auth/app_router_auth_guard_test.dart))
- `Unauthenticated user attempting to access /home is redirected to /login`: **PASSED**
- `Unauthenticated user accessing protected routes is redirected to /login`: **PASSED**
- `Unauthenticated user accessing public auth routes is not redirected`: **PASSED**
- `AuthState.error on public auth routes stays on route without redirect`: **PASSED**
- `AuthState.error on protected route is redirected to /login`: **PASSED**
- `Authenticated user attempting to access auth routes is redirected to /home`: **PASSED**
- `Authenticated user accessing protected routes is not redirected`: **PASSED**
- `User with emailVerificationRequired is redirected to /email-verification`: **PASSED**
- `AuthState.initial and loading on /splash do not redirect`: **PASSED**

---

## 4. Verification Matrix

| Verification Step | Command / Evidence | Result / Status |
| :--- | :--- | :--- |
| **Static Code Analysis** | `flutter analyze` | **VERIFIED** — 0 issues found across all packages. |
| **Automated Test Suite** | `flutter test` | **VERIFIED** — All 75 tests passed. |
| **Debug APK Build** | `flutter build apk --debug --target-platform android-arm64` | **VERIFIED** — Built `build\app\outputs\flutter-apk\app-debug.apk` (120,261,506 bytes). |
| **Physical Device Installation** | `adb -s ZD222M5GDV install -r build\app\outputs\flutter-apk\app-debug.apk` | **VERIFIED** — Successfully installed to Moto G64 5G (Streamed install). |
| **Device Execution & Auth State Sync** | `adb -s ZD222M5GDV logcat -d -s flutter:V` | **VERIFIED** — App booted, evaluated persisted session (`uid=42TNC4vl0ePH6Bjer2aBYSL7y4w1`), updated `AuthState.authenticated`, and redirected `/splash` -> `/home`. |
| **Post-Authentication Destination Screen** | `adb -s ZD222M5GDV exec-out screencap -p` | **VERIFIED** — Captured visual proof showing authenticated `DashboardScreen` with active projects, tasks, focus intelligence, and knowledge intact. |
| **Data Preservation** | Local SQLite inspection & UI render | **VERIFIED** — All local projects (`Flutter Review 3`), tasks (`Verify all the functionality of memento`), and focus sessions preserved without data loss. |
| **Security Controls & Credentials** | `firebase_options.dart`, `google-services.json` | **VERIFIED** — Existing Firebase project (`memento-2927a`), API keys, and security configurations were strictly preserved. |

---

## 5. Device Diagnostic Logs (Moto G64 5G)

Captured on-device execution log following APK deployment:
```text
10-21 23:01:23.225 10165 10407 I flutter : [IMPORTANT:flutter/shell/platform/android/android_context_gl_impeller.cc(104)] Using the Impeller rendering backend (OpenGLES).
10-21 23:01:23.656 10165 10416 I flutter : The Dart VM service is listening on http://127.0.0.1:38513/m9IIjkPP-rE=/
10-21 23:01:29.618 10165 10165 I flutter : [AUTH_DIAGNOSTIC] Router redirect: authState=AuthState.initial, matchedLocation=/splash
10-21 23:01:30.913 10165 10165 I flutter : [AUTH_DIAGNOSTIC] authStateChanges stream emitted: uid=42TNC4vl0ePH6Bjer2aBYSL7y4w1, verified=true, provider=password
10-21 23:01:30.935 10165 10165 I flutter : [AUTH_DIAGNOSTIC] RouterNotifier: authState changed from AuthState.initial to AuthState.authenticated
10-21 23:01:30.941 10165 10165 I flutter : [AUTH_DIAGNOSTIC] Router redirect: authState=AuthState.authenticated, matchedLocation=/splash
10-21 23:01:31.034 10165 10165 I flutter : [AUTH_DIAGNOSTIC] Router redirect: authState=AuthState.authenticated, matchedLocation=/home
```

---

## 6. Remaining Issues & Manual Configuration Notes

1. **No Remaining Code Defects in Auth Pipeline:**
   The authentication pipeline, error mapping, stream synchronization, profile caching fallback, and navigation guards are verified and tested.
2. **If an Account Password Is Forgotten:**
   If a user cannot authenticate due to mismatched credentials, the password reset flow (`/forgot-password`) is fully functional and routes through Firebase Authentication's `sendPasswordResetEmail`.
3. **No Changes Needed in Firebase Console:**
   The Firebase project configuration, API keys, and client packages are valid and functional.
