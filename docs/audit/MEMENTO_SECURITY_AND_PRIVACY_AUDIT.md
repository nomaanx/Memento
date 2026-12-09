# Memento — Security & Privacy Audit

- **Authentication**: Firebase Authentication (`firebase_auth`) + `GoogleSignIn` (`google_sign_in`). `GoRouter` `authRedirectGuard` blocks unauthenticated access to protected routes.
- **SQLite Account Separation**: All user-owned tables filter by `userId` (Firebase UID).
- **Sensitive Data & Logging**: `AuthRemoteDataSourceImpl` logs only diagnostic metadata (`emailLength`, `uid`, `code`) without logging passwords, OAuth tokens, or access tokens.
- **Release Signing**: `android/app/build.gradle.kts` currently uses `signingConfigs.getByName("debug")` for `release` builds; a proper release keystore must be configured before Play Store distribution.
