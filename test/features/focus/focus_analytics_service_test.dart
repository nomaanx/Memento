import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/analytics/domain/services/focus_analytics_service.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';

void main() {
  group('FocusAnalyticsService Unit Tests', () {
    const service = FocusAnalyticsService();
    final fixedNow = DateTime(2026, 10, 19, 14, 0, 0); // Monday

    test('Empty sessions return empty analytics without crashing', () {
      final data = service.calculate(
        sessions: [],
        projects: [],
        tasks: [],
        referenceNow: fixedNow,
      );

      expect(data.totalFocusSeconds, 0);
      expect(data.todayFocusSeconds, 0);
      expect(data.weekFocusSeconds, 0);
      expect(data.monthFocusSeconds, 0);
      expect(data.completedSessionsCount, 0);
      expect(data.activeDaysCount, 0);
      expect(data.currentStreakDays, 0);
      expect(data.projectBreakdown, isEmpty);
      expect(data.last7DaysDaily.length, 7);
      expect(data.heatmapCells.length, 35);
    });

    test('Correctly aggregates today, week, and month boundaries', () {
      final todaySession = FocusSession(
        id: '1',
        userId: 'u1',
        startTime: DateTime(2026, 10, 19, 10, 0, 0),
        plannedDuration: 1500,
        actualDuration: 1500, // 25 min
        status: FocusSessionStatus.completed,
        createdAt: DateTime(2026, 10, 19, 10, 0, 0),
      );

      final earlierThisWeekSession = FocusSession(
        id: '2',
        userId: 'u1',
        startTime: DateTime(2026, 10, 19, 8, 0, 0), // Today is Monday, so earlier today is this week
        plannedDuration: 3000,
        actualDuration: 3000, // 50 min
        status: FocusSessionStatus.completed,
        createdAt: DateTime(2026, 10, 19, 8, 0, 0),
      );

      final earlierThisMonthSession = FocusSession(
        id: '3',
        userId: 'u1',
        startTime: DateTime(2026, 10, 5, 10, 0, 0), // Previous week, but this month (Oct)
        plannedDuration: 1800,
        actualDuration: 1800, // 30 min
        status: FocusSessionStatus.completed,
        createdAt: DateTime(2026, 10, 5, 10, 0, 0),
      );

      final lastMonthSession = FocusSession(
        id: '4',
        userId: 'u1',
        startTime: DateTime(2026, 9, 20, 10, 0, 0), // September
        plannedDuration: 3600,
        actualDuration: 3600, // 60 min
        status: FocusSessionStatus.completed,
        createdAt: DateTime(2026, 9, 20, 10, 0, 0),
      );

      final data = service.calculate(
        sessions: [todaySession, earlierThisWeekSession, earlierThisMonthSession, lastMonthSession],
        projects: [],
        tasks: [],
        referenceNow: fixedNow,
      );

      // Today: session 1 + 2 = 1500 + 3000 = 4500
      expect(data.todayFocusSeconds, 4500);
      // Week: session 1 + 2 = 4500 (since today is Monday)
      expect(data.weekFocusSeconds, 4500);
      // Month: session 1 + 2 + 3 = 4500 + 1800 = 6300
      expect(data.monthFocusSeconds, 6300);
      // Total: 4500 + 1800 + 3600 = 9900
      expect(data.totalFocusSeconds, 9900);
      expect(data.completedSessionsCount, 4);
      expect(data.activeDaysCount, 3);
    });

    test('Calculates current focus streak correctly', () {
      // Sessions on today (Oct 19), yesterday (Oct 18), day before (Oct 17) -> 3-day streak
      final s1 = FocusSession(
        id: '1',
        userId: 'u1',
        startTime: DateTime(2026, 10, 19, 10, 0),
        plannedDuration: 1500,
        actualDuration: 1500,
        status: FocusSessionStatus.completed,
        createdAt: DateTime(2026, 10, 19, 10, 0),
      );
      final s2 = FocusSession(
        id: '2',
        userId: 'u1',
        startTime: DateTime(2026, 10, 18, 10, 0),
        plannedDuration: 1500,
        actualDuration: 1500,
        status: FocusSessionStatus.completed,
        createdAt: DateTime(2026, 10, 18, 10, 0),
      );
      final s3 = FocusSession(
        id: '3',
        userId: 'u1',
        startTime: DateTime(2026, 10, 17, 10, 0),
        plannedDuration: 1500,
        actualDuration: 1500,
        status: FocusSessionStatus.completed,
        createdAt: DateTime(2026, 10, 17, 10, 0),
      );

      final data = service.calculate(
        sessions: [s1, s2, s3],
        projects: [],
        tasks: [],
        referenceNow: fixedNow,
      );

      expect(data.currentStreakDays, 3);
    });

    test('Resolves project breakdown both from direct project link and task association', () {
      final projectA = Project(
        id: 'proj_a',
        name: 'Project Alpha',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: 'u1',
      );
      final taskUnderA = AppTask(
        id: 'task_a1',
        projectId: 'proj_a',
        title: 'Task in Alpha',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: 'u1',
      );

      final sessionDirect = FocusSession(
        id: 's1',
        userId: 'u1',
        projectId: 'proj_a',
        startTime: DateTime(2026, 10, 19, 9, 0),
        plannedDuration: 1800,
        actualDuration: 1800, // 30 min
        status: FocusSessionStatus.completed,
        createdAt: DateTime.now(),
      );

      final sessionViaTask = FocusSession(
        id: 's2',
        userId: 'u1',
        taskId: 'task_a1', // Derives project from task_a1
        startTime: DateTime(2026, 10, 19, 11, 0),
        plannedDuration: 1800,
        actualDuration: 1800, // 30 min
        status: FocusSessionStatus.completed,
        createdAt: DateTime.now(),
      );

      final data = service.calculate(
        sessions: [sessionDirect, sessionViaTask],
        projects: [projectA],
        tasks: [taskUnderA],
        referenceNow: fixedNow,
      );

      expect(data.projectBreakdown.length, 1);
      expect(data.projectBreakdown.first.projectName, 'Project Alpha');
      expect(data.projectBreakdown.first.focusMinutes, 60);
      expect(data.projectBreakdown.first.percentage, 1.0);
    });

    test('Calculates estimation accuracy ratio accurately', () {
      final s1 = FocusSession(
        id: '1',
        userId: 'u1',
        startTime: DateTime.now(),
        plannedDuration: 1500, // 25 min planned
        actualDuration: 1500, // 25 min actual
        status: FocusSessionStatus.completed,
        createdAt: DateTime.now(),
      );

      final s2 = FocusSession(
        id: '2',
        userId: 'u1',
        startTime: DateTime.now(),
        plannedDuration: 1500, // 25 min planned
        actualDuration: 1800, // 30 min actual (ran longer)
        status: FocusSessionStatus.completed,
        createdAt: DateTime.now(),
      );

      final data = service.calculate(
        sessions: [s1, s2],
        projects: [],
        tasks: [],
        referenceNow: fixedNow,
      );

      expect(data.totalPlannedSeconds, 3000);
      expect(data.totalActualSecondsOnEstimated, 3300);
      expect(data.estimationAccuracyRatio, 1.1); // 3300 / 3000 = 1.1
    });
  });
}
