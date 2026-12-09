import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/analytics/domain/services/focus_analytics_service.dart';
import 'package:memento/features/focus/domain/entities/focus_session.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';

void main() {
  const service = FocusAnalyticsService();
  final testRefDate = DateTime(2026, 10, 22, 14, 0, 0); // Thursday

  group('FocusAnalyticsService Aggregation Tests', () {
    test('Empty sessions list returns valid zero metrics without error', () {
      final result = service.calculate(
        sessions: [],
        projects: [],
        tasks: [],
        referenceNow: testRefDate,
      );

      expect(result.totalFocusSeconds, 0);
      expect(result.todayFocusSeconds, 0);
      expect(result.weekFocusSeconds, 0);
      expect(result.monthFocusSeconds, 0);
      expect(result.completedSessionsCount, 0);
      expect(result.cancelledSessionsCount, 0);
      expect(result.averageCompletedDurationSeconds, 0);
      expect(result.currentStreakDays, 0);
      expect(result.projectBreakdown, isEmpty);
      expect(result.last7DaysDaily.length, 7);
      expect(result.heatmapCells.length, 35);
    });

    test('Completed sessions are correctly aggregated into total, daily, and weekly focus', () {
      final sessions = [
        // Completed today (25m = 1500s)
        FocusSession(
          id: 's1',
          userId: 'user1',
          projectId: 'p1',
          startTime: DateTime(2026, 10, 22, 10, 0),
          endTime: DateTime(2026, 10, 22, 10, 25),
          plannedDuration: 1500,
          actualDuration: 1500,
          status: FocusSessionStatus.completed,
          createdAt: DateTime(2026, 10, 22, 10, 0),
        ),
        // Completed yesterday (45m = 2700s)
        FocusSession(
          id: 's2',
          userId: 'user1',
          projectId: 'p1',
          startTime: DateTime(2026, 10, 21, 15, 0),
          endTime: DateTime(2026, 10, 21, 15, 45),
          plannedDuration: 2700,
          actualDuration: 2700,
          status: FocusSessionStatus.completed,
          createdAt: DateTime(2026, 10, 21, 15, 0),
        ),
      ];

      final projects = [
        Project(
          id: 'p1',
          name: 'AI Engineering',
          category: 'Work',
          priority: 'high',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
      ];

      final result = service.calculate(
        sessions: sessions,
        projects: projects,
        tasks: [],
        referenceNow: testRefDate,
      );

      expect(result.totalFocusSeconds, 4200);
      expect(result.todayFocusSeconds, 1500);
      expect(result.weekFocusSeconds, 4200);
      expect(result.completedSessionsCount, 2);
      expect(result.averageCompletedDurationSeconds, 2100);
      expect(result.currentStreakDays, 2);
      expect(result.projectBreakdown.length, 1);
      expect(result.projectBreakdown.first.projectName, 'AI Engineering');
      expect(result.projectBreakdown.first.focusMinutes, 70);
    });

    test('Cancelled and incomplete sessions are excluded from completed focus metrics', () {
      final sessions = [
        // Completed session (25m)
        FocusSession(
          id: 's1',
          userId: 'user1',
          startTime: DateTime(2026, 10, 22, 9, 0),
          plannedDuration: 1500,
          actualDuration: 1500,
          status: FocusSessionStatus.completed,
          createdAt: DateTime(2026, 10, 22, 9, 0),
        ),
        // Cancelled session (ran for 10m before user cancelled)
        FocusSession(
          id: 's2',
          userId: 'user1',
          startTime: DateTime(2026, 10, 22, 11, 0),
          plannedDuration: 1500,
          actualDuration: 600,
          status: FocusSessionStatus.cancelled,
          createdAt: DateTime(2026, 10, 22, 11, 0),
        ),
        // In-flight running session
        FocusSession(
          id: 's3',
          userId: 'user1',
          startTime: DateTime(2026, 10, 22, 13, 0),
          plannedDuration: 1500,
          actualDuration: 300,
          status: FocusSessionStatus.running,
          createdAt: DateTime(2026, 10, 22, 13, 0),
        ),
      ];

      final result = service.calculate(
        sessions: sessions,
        projects: [],
        tasks: [],
        referenceNow: testRefDate,
      );

      expect(result.completedSessionsCount, 1);
      expect(result.cancelledSessionsCount, 1);
      // Only the completed session's duration is counted in focus seconds
      expect(result.totalFocusSeconds, 1500);
      expect(result.todayFocusSeconds, 1500);
      expect(result.averageCompletedDurationSeconds, 1500);
    });

    test('Task-linked session without direct projectId resolves project via task link', () {
      final sessions = [
        FocusSession(
          id: 's1',
          userId: 'user1',
          taskId: 't1', // No direct projectId
          startTime: DateTime(2026, 10, 22, 10, 0),
          plannedDuration: 1800,
          actualDuration: 1800,
          status: FocusSessionStatus.completed,
          createdAt: DateTime(2026, 10, 22, 10, 0),
        ),
      ];

      final tasks = [
        AppTask(
          id: 't1',
          title: 'Implement AI Model Logic',
          projectId: 'p_ml',
          status: 'in_progress',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
      ];

      final projects = [
        Project(
          id: 'p_ml',
          name: 'Machine Learning Foundations',
          category: 'Learning',
          priority: 'high',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
      ];

      final result = service.calculate(
        sessions: sessions,
        projects: projects,
        tasks: tasks,
        referenceNow: testRefDate,
      );

      expect(result.projectBreakdown.length, 1);
      expect(result.projectBreakdown.first.projectId, 'p_ml');
      expect(result.projectBreakdown.first.projectName, 'Machine Learning Foundations');
      expect(result.projectBreakdown.first.focusMinutes, 30);
      expect(result.projectBreakdown.first.percentage, 1.0);
    });
  });
}
