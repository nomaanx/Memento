# Memento Focus Intelligence — Technical Architecture & Specification

## 1. Feature Overview

**Memento Focus Intelligence** is a unified productivity intelligence subsystem built within Memento (a digital second brain for Android and Flutter). Rather than serving as an isolated stopwatch or a disconnected analytics dashboard, Focus Intelligence tightly links the application's core productivity modules—**Projects**, **Tasks**, **Goals**, **Calendar**, **Dashboard**, and **Analytics**—through a shared, persisted SQLite focus-session infrastructure.

### Key Capabilities
1. **Interactive Focus Studio**: Dedicated full-featured timer with support for 25m, 45m, 60m presets and custom duration selection, task/project association, session status management (start, pause, resume, complete, cancel, reset), and live history.
2. **Deterministic Timer Engine**: Timestamp-anchored duration calculations that exclude paused durations, survive widget unmounting and app lifecycle shifts, and auto-complete safely upon timer expiration.
3. **Cross-Module Contextual Integration**: Quick Focus initiation from Task Details and Project Details screens with prepopulated metadata, displaying real-time task and project focus metrics (total time, session count, estimation accuracy).
4. **Comprehensive Productivity Analytics**: Pure SQL-driven metrics including today, current week, and current month totals, active day count, consecutive streak, 7-day daily focus time bar chart (`fl_chart`), 35-day calendar activity heatmap with intensity bands and tap-inspection, and project focus distribution.
5. **Deterministic Rule-Based Insights Engine**: 8 transparent heuristics (Consistency, Focus Trend, Task Carryover, Project Attention, Focus Distribution, Estimation Accuracy, Goal Progress, and Weekly Reflection) grounded entirely in verified local SQLite records—without external AI APIs, fabricated claims, or privacy leaks.
6. **Smart Daily Planner**: Multi-factor priority-scoring engine (+30 priority, +50 overdue, +40 due today, +25 due soon, +5 project context) that schedules tasks against a user-configurable daily focus time budget with dismissal overrides and direct "Start Focus" actions.
7. **Unified Dashboard Integration**: Contextual dashboard widgets including active focus session banners, focus intelligence summary metrics, top productivity insight cards, and today's top recommended plan items.

---

## 2. Focus-Session Lifecycle & State Machine

```
               ┌────────────────────────┐
               │         idle           │
               └───────────┬────────────┘
                           │ start(task?, project?, duration)
                           ▼
               ┌────────────────────────┐
        ┌─────▶│        running         │◀────┐
        │      └───────────┬────────────┘     │
        │                  │ pause()          │ resume()
        │                  ▼                  │
        │      ┌────────────────────────┐     │
        │      │         paused         │─────┘
        │      └───────────┬────────────┘
        │                  │
        │ cancel()         │ cancel()
        ▼                  ▼
┌──────────────┐     ┌──────────────┐
│  cancelled   │     │  completed   │◀─── complete() or timer auto-finish
└──────────────┘     └──────────────┘
```

### State Transitions & Guarantees
- **Idle**: No active session in memory. User selects planned duration (e.g., 25 min default) and optional task/project binding.
- **Running**:
  - `startTime` recorded as immutable epoch timestamp.
  - Active tick loop runs once per second to recalculate remaining and elapsed time against the system clock (`DateTime Function()`).
  - Active session state persisted to SQLite so app termination can recover the session without treating offline time as focus time.
- **Paused**:
  - `_pauseStartTime` is captured.
  - Ticking is halted.
  - Upon `resume()`, elapsed pause interval `(resumeTime - _pauseStartTime)` is appended to `_totalPausedSeconds`. Paused periods are never counted toward active focus duration.
- **Completed**:
  - `actualDuration` is locked to net active elapsed seconds.
  - `endTime` recorded.
  - Status saved as `'completed'` in SQLite.
  - Linked task/project focus statistics, analytics aggregates, insights, and planner invalidations are triggered across Riverpod providers.
  - Completion summary banner is presented with option to start another session or review tasks.
  - Tasks are *not* automatically marked done unless the user explicitly completes the task.
- **Cancelled**:
  - Session status saved as `'cancelled'` with actual elapsed duration up to cancellation point and reason `'User cancelled'`.
  - Timer resets safely to idle.

---

## 3. Data Model

### Entity: `FocusSession`
Located at `lib/features/focus/domain/entities/focus_session.dart`:

| Field | Type | Description |
|---|---|---|
| `id` | `String` | Unique UUID primary key (`v4` format). |
| `userId` | `String` | Local authenticated user ID (matches Memento auth model). |
| `taskId` | `String?` | Nullable foreign key referencing `tasks.id`. |
| `projectId` | `String?` | Nullable foreign key referencing `projects.id`. |
| `startTime` | `DateTime` | Epoch timestamp when the session began. |
| `endTime` | `DateTime?` | Epoch timestamp when completed or cancelled. |
| `plannedDuration` | `int` | Intended duration in seconds (e.g., 1500 for 25 min). |
| `actualDuration` | `int` | Net focused duration in seconds (excluding pauses). |
| `status` | `FocusSessionStatus` | Enum: `running`, `paused`, `completed`, `cancelled`. |
| `interruptionCount` | `int` | Total number of times the session was paused. |
| `createdAt` | `DateTime` | Creation epoch timestamp. |
| `completionReason` | `String?` | Informative reason (e.g., `'completed'`, `'cancelled'`). |

### Status Representation
Persisted as plain lowercase strings in SQLite (`'running'`, `'paused'`, `'completed'`, `'cancelled'`).

---

## 4. Database Schema & Migration (Version 3 to 4)

### SQLite Migration
Added in `lib/core/storage/native_storage.dart` and `lib/core/storage/web_storage.dart` under schema version 4:

```sql
CREATE TABLE focus_sessions (
  id TEXT PRIMARY KEY,
  userId TEXT NOT NULL,
  taskId TEXT,
  projectId TEXT,
  startTime INTEGER NOT NULL,
  endTime INTEGER,
  plannedDuration INTEGER NOT NULL,
  actualDuration INTEGER NOT NULL,
  status TEXT NOT NULL,
  interruptionCount INTEGER NOT NULL DEFAULT 0,
  createdAt INTEGER NOT NULL,
  completionReason TEXT,
  FOREIGN KEY (taskId) REFERENCES tasks (id) ON DELETE SET NULL,
  FOREIGN KEY (projectId) REFERENCES projects (id) ON DELETE SET NULL
);

CREATE INDEX idx_focus_sessions_user ON focus_sessions(userId);
CREATE INDEX idx_focus_sessions_start ON focus_sessions(startTime);
CREATE INDEX idx_focus_sessions_task ON focus_sessions(taskId);
CREATE INDEX idx_focus_sessions_project ON focus_sessions(projectId);
```

### Safety & Integrity Guarantees
- **Preservation of Existing Data**: The migration checks `if (oldVersion < 4)` without altering, dropping, or re-creating tables `projects`, `tasks`, `notes`, `tags`, or module tables.
- **Foreign Key `ON DELETE SET NULL`**: If a project or task is deleted by the user, SQLite sets `taskId = NULL` or `projectId = NULL` on related focus sessions. **Historical focus duration records are never lost or deleted.**
- **Indexes**: Dedicated B-tree indexes optimize query performance for user-scoped date ranges, task statistics, and project breakdown aggregations.

---

## 5. Focus Timer Engine & Calculations

### Reliable Elapsed Time Calculation
Rather than incrementing a raw integer counter that drifts or freezes during backgrounding, the `FocusTimerNotifier` calculates:

$$\text{Active Elapsed Seconds} = (\text{Clock.now()} - \text{startTime}) - \text{Total Paused Seconds}$$

$$\text{Remaining Seconds} = \max(0, \text{plannedDuration} - \text{Active Elapsed Seconds})$$

When paused:
- `_pauseStartTime = Clock.now()`
- On resume: `_totalPausedSeconds += (Clock.now() - _pauseStartTime)`

### Injectable Clock for Deterministic Testing
`FocusTimerNotifier` accepts an optional `DateTime Function() clock` parameter. This allows unit tests to simulate passing time, interruptions, and auto-completion deterministically without `Future.delayed` or flaky real-time waits.

---

## 6. Productivity Analytics Specifications

Implemented in `lib/features/analytics/domain/services/focus_analytics_service.dart`.

### Metric Definitions
1. **Total Focus Time**: Sum of `actualDuration` across all sessions with status `completed` belonging to the current user.
2. **Today's Focus Time**: Sum of `actualDuration` for completed sessions whose `startTime` falls between `startOfDay` (00:00:00.000) and `endOfDay` (23:59:59.999) in the user's local timezone.
3. **Current Week Focus Time**: Sum of `actualDuration` for completed sessions between Monday 00:00:00 and Sunday 23:59:59 of the current calendar week.
4. **Current Month Focus Time**: Sum of `actualDuration` for completed sessions from the 1st day of the current month to the last day of the current month.
5. **Completed Sessions Count**: Total sessions where `status == FocusSessionStatus.completed`.
6. **Interrupted / Cancelled Sessions Count**: Sessions where `status == FocusSessionStatus.cancelled` OR `interruptionCount > 0`.
7. **Average Session Duration**: Total completed `actualDuration` divided by completed session count.
8. **Active Days Count**: Distinct local calendar dates (`YYYY-MM-DD`) having at least one completed session with $\ge 60$ seconds duration.
9. **Current Streak**: Consecutive daily count of active days walking backward from today (or yesterday if today has not yet logged a session).
10. **Estimation Accuracy Ratio**:
    $$\text{Accuracy Ratio} = \frac{\sum \text{Tracked Focus Minutes}}{\sum \text{Estimated Minutes}}$$
    Computed across tasks that possess both a valid positive `estimatedMinutes` and tracked focus sessions.

### Visualizations
- **7-Day Bar Chart**: Visualized with `fl_chart` `BarChart`. Displays daily focus minutes for the past 7 days with formatted weekday labels (`Mon`, `Tue`, etc.) and rounded bar rods.
- **35-Day Activity Heatmap**: 5-week calendar grid (35 cells). Intensity buckets:
  - 0 minutes: Neutral outline / low opacity surface
  - 1–25 minutes: Low intensity primary color (25% opacity)
  - 26–50 minutes: Medium intensity primary color (55% opacity)
  - 51+ minutes: High intensity primary color (90% opacity)
  - Tap-to-inspect displays the exact date and focused duration in a clean feedback toast.
- **Project Focus Distribution**: Horizontal breakdown bars indicating relative proportion of focus time spent per project.

---

## 7. Productivity Insights Engine (Rule-Based Heuristics)

Located in `lib/features/focus/domain/services/productivity_insights_engine.dart`.
Zero external network calls or probabilistic LLMs. All insights return typed `ProductivityInsight` objects with `id`, `title`, `explanation`, `evidence`, `recommendation`, `relevance`, and `suggestedAction`.

| Rule Type | Heuristic Condition | Evidence Generated | Recommendation |
|---|---|---|---|
| **Consistency** | Active days in current week $\ge 3$. | "You logged focus time on $X$ days this week ($Y$m total)." | Maintain consistent daily cadence rather than sporadic marathons. |
| **Focus Trend** | Compares current week focus minutes with previous 7-day period. | "Focus time changed by $+X\%$ ($A$m vs $B$m)." | Reinforces positive momentum or advises gentle pacing adjustment. |
| **Task Carryover** | Incomplete tasks where `dueDate < today`. | "$N$ tasks have passed their deadline." | Suggests reviewing priorities and updating realistic schedules. |
| **Project Attention** | Project has $\ge 3$ tasks with $< 30\%$ completion and low focus. | "Project '$P$' has $X$ remaining tasks and only $Y$m tracked." | Suggests scheduling a dedicated focus block to break inertia. |
| **Focus Distribution** | Single project accounts for $> 60\%$ of total weekly focus. | "$P$ received $X\%$ of all tracked focus time." | Highlights work distribution across project portfolio. |
| **Estimation Accuracy** | $\ge 2$ tasks with tracked time vs estimates. | "Actual focus time was $X\%$ of original estimates." | Provides calibrated feedback on whether tasks are under- or over-estimated. |
| **Goal Progress** | Active goals nearing target date with $< 50\%$ progress. | "Goal '$G$' target is approaching with $X\%$ progress." | Recommends linking upcoming focus blocks directly to key milestones. |
| **Weekly Reflection** | Generated weekly; synthesizes completed sessions, total minutes, completed tasks, and streak. | "$N$ sessions, $H$h $M$m tracked, $T$ tasks completed." | Encourages structured weekly retrospective. |

---

## 8. Smart Daily Planner Scoring Algorithm

Located in `lib/features/focus/domain/services/daily_planner_engine.dart`.

### Scoring Formula
For each uncompleted task $t$ not dismissed by the user:

$$\text{Score}(t) = S_{\text{priority}}(t) + S_{\text{due}}(t) + S_{\text{project}}(t)$$

Where:
- **Priority Score ($S_{\text{priority}}$)**:
  - `urgent`: $+40$
  - `high`: $+30$
  - `medium`: $+20$
  - `low` / none: $+10$
- **Due Date Urgency ($S_{\text{due}}$)**:
  - Overdue ($\text{dueDate} < \text{today}$): $+50$
  - Due today ($\text{dueDate} == \text{today}$): $+40$
  - Due in $\le 3$ days: $+25$
  - Due in $\le 7$ days: $+10$
  - Future / none: $+0$
- **Project Association ($S_{\text{project}}$)**:
  - Associated with an active project: $+5$
  - Standalone: $+0$

### Tie-Breaking & Budget Constraints
- **Tie-Breaking**: If two tasks have equal scores, the task with the earlier `dueDate` takes precedence. If dates are equal, earlier `createdAt` breaks the tie.
- **Available Time Budget**: The user can specify an available time budget for today (default: 120 minutes). The planner accumulates task estimated durations (using 25 minutes default if unestimated). If total planned time exceeds the budget, `DailyPlan.exceedsAvailableTime` flag is set, visually alerting the user without blocking actions.
- **User Dismissal**: Users can dismiss a recommendation for the day without modifying the underlying task. Dismissals are maintained in memory state for the active planning session.

---

## 9. State Management & Lifecycle

- **Architecture**: Riverpod `StateNotifierProvider` and `FutureProvider`.
- **Timer Provider**: `focusTimerProvider` (`FocusTimerNotifier`) maintains active session state independently of widget tree mount status. Navigating between Dashboard, Projects, Tasks, and Focus Studio preserves timer ticking without disruption.
- **Analytics Provider**: `focusAnalyticsProvider` reacts to session completions, refreshing aggregates without requiring manual app reloads.
- **Planner Provider**: `dailyPlanProvider` dynamically recalculates recommendations when tasks, dismissals, or time budget change.

---

## 10. Privacy & Data Safety Guarantees

- **100% On-Device Storage**: All focus sessions, timer logs, and statistics are stored exclusively in the local SQLite database.
- **Zero Cloud Leakage**: No telemetry, analytics pings, or focus timestamps are transmitted to external servers.
- **Account Isolation**: All queries filter by `userId` to ensure strict separation in multi-account scenarios.
- **Preservation on Deletion**: Foreign key constraints use `ON DELETE SET NULL`. Deleting a project or task never purges focus records.
