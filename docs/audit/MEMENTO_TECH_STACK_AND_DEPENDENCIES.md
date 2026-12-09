# Memento — Technology Stack & Dependencies

| Technology | Version (`pubspec.yaml`) | Purpose | Active Usage |
|---|---|---|---|
| **Flutter / Dart** | `3.47.2` / `^3.13.2` | Cross-platform UI & runtime | Yes |
| **flutter_riverpod** | `^3.4.3` | State management (`Notifier`, `AsyncNotifier`, `Provider`) | Yes |
| **go_router** | `^18.0.1` | Declarative routing & `authRedirectGuard` | Yes |
| **sqflite** (+ `sqflite_common_ffi`) | `^2.3.3` | Primary local productivity database | Yes |
| **firebase_core / firebase_auth** | `^4.14.0` / `^6.6.1` | Firebase initialization & user authentication | Yes |
| **google_sign_in** | `^6.2.1` | Native Google OAuth on Android | Yes |
| **cloud_firestore** | `^6.9.0` | Optional non-fatal user profile & device token sync | Secondary only (not primary DB) |
| **firebase_messaging** | `^16.6.0` | FCM token registration & foreground/background listeners | Configured (no backend trigger for SQLite tasks) |
| **firebase_ai** | `4.0.0` | Gemini AI Goal Agent & tool calling | Yes |
| **flutter_local_notifications** | `^22.3.0` | Device-local scheduled & immediate notifications | Yes |
| **timezone** | `0.11.1` | Local timezone scheduling (`tz.local`) | Yes |
| **shared_preferences** | `^2.5.5` | Theme mode & notification preferences | Yes |
| **flutter_secure_storage** | `^11.0.0` | Secure key/value storage | Configured |
| **fl_chart** | `^1.2.0` | Analytics charts | Yes |
| **table_calendar** | `^3.2.1` | Calendar month/day UI | Yes |
| **freezed_annotation / json_serializable** | `^3.1.0` / `^6.14.1` | Immutable models & JSON serialization | Yes |
| **mocktail** | `^1.0.5` | Unit/widget test mocking | Dev/Test |
