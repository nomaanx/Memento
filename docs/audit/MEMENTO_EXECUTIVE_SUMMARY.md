# Memento — Executive Summary

## 1. What Memento Is
Memento is a cross-platform (Android, Web, Desktop-capable) personal productivity application built with **Flutter 3.47.2** and **Dart 3.13.2**. It combines task management, goal/milestone tracking, project organization, knowledge notes, daily journaling, calendar scheduling, Pomodoro-style focus sessions with a consistency grid, productivity analytics, local notifications, and an AI Goal Agent.

## 2. Problem It Solves & Target Users
- **Problem**: Fragmented personal productivity tools that separate tasks, goals, notes, focus timers, and analytics.
- **Target Users**: Students, software engineers, and knowledge workers managing projects, deadlines, study routines, and deep-work sessions.

## 3. Core Application Modules (13 Audited Modules)
1. Authentication (`firebase_auth`, `google_sign_in`)
2. Dashboard / Home
3. Task Management (`sqflite`)
4. Project Management (`sqflite`)
5. Goal & Milestone Management (`sqflite`)
6. Knowledge / Notes (`sqflite`)
7. Journal (`sqflite`)
8. Calendar / Schedule (`table_calendar`, `sqflite`)
9. Focus Sessions & Consistency Grid (`sqflite`)
10. Notifications & Reminders (`flutter_local_notifications`, `timezone`, `firebase_messaging`)
11. Analytics / Productivity Analysis (`fl_chart`)
12. AI Goal Agent (`firebase_ai`)
13. Explore, Search, Documents & Profile/Settings (`shared_preferences`, `flutter_secure_storage`)

## 4. Architecture & Tech Stack Summary
- **State Management**: `flutter_riverpod` (`^3.4.3`)
- **Routing**: `go_router` (`^18.0.1`) with auth redirect guard
- **Primary Database**: Local SQLite (`sqflite` `^2.3.3`)
- **Authentication**: Firebase Authentication (`firebase_auth` `^6.6.1`) + Google Sign-In (`google_sign_in` `^6.2.1`)
- **Design System**: SignalFoundry palette (`Graphite #111318`, `Porcelain #F9FAF8`, `Technical Indigo #3B50D9`, `Ledger Border #E5E7EB`)

## 5. Overall Testing & Readiness Status
- `flutter analyze`: **0 issues**
- `flutter test`: **136 passed, 0 failed**
- **Readiness**: **Ready for Demonstration / External Review** with documented hardware-verification caveats (physical Android device was not connected during this session for live Google Sign-In, Android 13+ notification delivery, and live `firebase_ai` quota testing).
