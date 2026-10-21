# Memento Focus Intelligence — Testing & Verification Guide

## 1. Test Suite Architecture & Coverage

Memento Focus Intelligence has been rigorously validated across four tiers of testing:
1. **Domain & Entity Unit Tests**: Serialization, status parsing, copyWith, formatting.
2. **Engine & Business Logic Unit Tests**: Timer clock mechanics, pause accumulation, SQLite migrations, analytics aggregations, deterministic insights generation, daily planner heuristic scoring.
3. **Widget & Presentation Tests**: Focus Studio dial rendering, timer chip updates, theme adaptability (Light & Dark modes), layout bounds.
4. **End-to-End Integration Tests**: Full user lifecycle from project & task creation, focus tracking, pause/resume, completion, analytics updates, to project deletion preservation.

---

## 2. Test Execution Commands & Results

### Suite Summary Table

| Test Suite | File Path | Test Count | Pass / Fail | Description |
|---|---|---|---|---|
| **Daily Planner Engine** | `test/features/focus/daily_planner_test.dart` | 5 | **5 / 0 PASS** | Prioritization scoring, due date urgency, budget limit detection, task dismissals, empty state. |
| **Focus Analytics Service** | `test/features/focus/focus_analytics_service_test.dart` | 5 | **5 / 0 PASS** | Today/week/month boundaries, streak calculations, project distribution, estimation accuracy ratio. |
| **Focus Session Entity** | `test/features/focus/focus_session_entity_test.dart` | 4 | **4 / 0 PASS** | Status enum parsing, map serialization/deserialization, duration formatting, copyWith. |
| **Focus Session Repository** | `test/features/focus/focus_session_repository_test.dart` | 2 | **2 / 0 PASS** | SQLite CRUD insertion, retrieval by userId, filtering by task and project. |
| **Focus Studio Widget** | `test/features/focus/focus_studio_screen_test.dart` | 3 | **3 / 0 PASS** | Dial rendering, duration chip selection, Light & Dark mode compatibility without overflow. |
| **Focus Timer Notifier** | `test/features/focus/focus_timer_test.dart` | 7 | **7 / 0 PASS** | Timer lifecycle, start/pause/resume/complete/cancel/reset, pause interval exclusion, auto-finish. |
| **Productivity Insights** | `test/features/focus/productivity_insights_test.dart` | 8 | **8 / 0 PASS** | Consistency, trend comparison, task carryover, project attention, distribution, estimation, goal, reflection. |
| **Database Migration v1-v4**| `test/database_migration_test.dart` | 3 | **3 / 0 PASS** | Migration v1->v2, v2->v3, and v3->v4 verifying table creation and `ON DELETE SET NULL`. |
| **Project-Task Integration**| `test/project_task_integration_test.dart` | 5 | **5 / 0 PASS** | Project-task linking, progress computation, overdue task calculations, zero division safety. |
| **E2E Focus Integration** | `test/focus_intelligence_integration_test.dart` | 1 | **1 / 0 PASS** | Comprehensive multi-module workflow: Project -> Task -> Session -> Pause/Resume -> Complete -> Stats -> Deletion safety. |
| **Existing Notes Test** | `test/features/notes/data/note_repository_test.dart` | 1 | **1 / 0 PASS** | Note metadata and tags preservation regression test. |
| **Total Automated Tests** | — | **52** | **52 / 0 PASS** | **100% Pass Rate** |

---

## 3. Detailed Verification Execution Commands

### A. Static Code Analysis
```powershell
flutter analyze
```
**Outcome:**
```
Analyzing memento...
No issues found! (ran in 23.9s)
Exit Code: 0
```

### B. All Unit & Integration Tests
```powershell
flutter test
```
**Outcome:**
```
00:08 +52: All tests passed!
Exit Code: 0
```

### C. Database Migration Test Specifically
```powershell
flutter test test/database_migration_test.dart
```
**Outcome:**
```
00:00 +0: Database migration from v1 to v2 works and uses ON DELETE SET NULL
00:00 +1: Database migration from v2 to v3 creates new module tables and preserves data
00:00 +2: Database migration from v3 to v4 creates focus_sessions table and preserves all existing data and handles ON DELETE SET NULL
00:00 +3: All tests passed!
Exit Code: 0
```

### D. End-to-End Integration Test
```powershell
flutter test test/focus_intelligence_integration_test.dart
```
**Outcome:**
```
00:00 +0: Memento Focus Intelligence End-to-End Integration Flow Full lifecycle: project -> task -> focus session -> pause/resume/complete -> stats -> project deletion preservation
00:00 +1: All tests passed!
Exit Code: 0
```

---

## 4. Manual Verification Steps for Live Physical / Emulator Device

Follow this scripted procedure to manually test the feature on an Android device or emulator:

### Step 1: Launch Application & Verify Dashboard
- Open Memento.
- Verify the **Dashboard** displays the **Productivity Module** quick filter, the **Focus** button under Quick Capture, and the **Today's Recommended Plan** card.

### Step 2: Create a Project and Task
- Navigate to **Projects** $\rightarrow$ tap `+` $\rightarrow$ create project `"Thesis Research"`.
- Navigate to **Tasks** $\rightarrow$ create task `"Literature Review"`, assign it to `"Thesis Research"`, set Priority to `"High"`, and set Due Date to Today.

### Step 3: Start Focus Session from Task Context
- Tap into `"Literature Review"` Task Details screen.
- Observe the **Focus & Time Spent** card showing 0m recorded.
- Tap **"Start Focus"**.
- Confirm that the app navigates to **Focus Studio** with `"Literature Review"` pre-selected in the Task dropdown and `"Thesis Research"` pre-selected in the Project dropdown.

### Step 4: Timer Operation (Start, Pause, Resume)
- Select the `25m` chip.
- Tap **"Start Focus"** (play button).
- Observe the dial begin ticking smoothly with remaining time displaying `24:59`.
- Tap **"Pause"**. Confirm the status badge updates to `Paused` with pause icon.
- Wait 5 seconds, then tap **"Resume"**. Observe that remaining time continues smoothly without skipping or losing paused time.

### Step 5: Session Completion
- Tap the **"Complete"** button (checkmark).
- Confirm the completion summary banner appears: *"Focus session completed! Great work staying focused."*
- Verify the session appears in the **Recent Sessions** card with start time, duration, and task link.

### Step 6: Verify Task & Project Statistics
- Return to `"Literature Review"` Task Details screen.
- Confirm the **Focus & Time Spent** card now shows the tracked focus time and 1 completed session.
- Return to `"Thesis Research"` Project Details screen.
- Confirm the project focus card shows recorded focus time and 1 session.

### Step 7: Inspect Analytics & Heatmap
- Navigate to **Analytics** screen.
- Verify the metrics grid reflects:
  - Total Focus Time, Today's Focus Time, Week Focus Time, Month Focus Time.
  - Active Days count and Consecutive Streak.
- Verify the **Daily Focus Time** bar chart plots the session on today's weekday bar.
- Verify the **35-Day Activity Heatmap** displays an intensity cell on today's date.
- Tap on today's cell to inspect the tooltip/feedback toast confirming the date and duration.

### Step 8: Test Smart Daily Planner
- Return to Dashboard or Planner.
- Verify `"Literature Review"` appears at the top of recommendations due to High Priority and Due Today score bonuses.
- Dismiss the task to verify the dismiss override works cleanly.

### Step 9: Verify Project Deletion Data Safety
- Navigate to Projects and delete `"Thesis Research"`.
- Return to Analytics or Focus Studio history.
- Confirm all recorded focus durations remain intact, with the task/project association gracefully unlinked (`ON DELETE SET NULL`).

---

## 5. Known Limitations & Boundaries
1. **Sound & Haptics**: Native vibration and audio chime rely on platform services; on desktop/test environments audio notifications are bypassed gracefully.
2. **Background Execution**: When the app is in the background or device sleeps, the timer relies on immutable wall-clock delta calculation upon foregrounding rather than keeping a high-power wake-lock CPU thread active.
3. **Local Storage**: Focus sessions reside in local SQLite. They are backed up only if device-level application backup or manual export is performed.
