import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/focus/domain/services/daily_planner_engine.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';

void main() {
  group('DailyPlannerEngine Unit Tests', () {
    const engine = DailyPlannerEngine();
    final fixedNow = DateTime(2026, 10, 19, 9, 0, 0);

    test('Overdue tasks rank highest in recommendation order', () {
      final overdueTask = AppTask(
        id: 't_overdue',
        title: 'Overdue Bug Fix',
        status: 'pending',
        priority: 'Medium',
        dueDate: fixedNow.subtract(const Duration(days: 2)),
        createdAt: fixedNow.subtract(const Duration(days: 5)),
        updatedAt: fixedNow,
        userId: 'u1',
      );

      final upcomingTask = AppTask(
        id: 't_upcoming',
        title: 'Future Feature',
        status: 'pending',
        priority: 'High',
        dueDate: fixedNow.add(const Duration(days: 5)),
        createdAt: fixedNow.subtract(const Duration(days: 1)),
        updatedAt: fixedNow,
        userId: 'u1',
      );

      final plan = engine.generatePlan(
        tasks: [upcomingTask, overdueTask],
        availableMinutes: 120,
        referenceNow: fixedNow,
      );

      expect(plan.recommendedTasks.isNotEmpty, isTrue);
      // Overdue score: 50 (overdue) + 20 (medium) = 70 pts
      // Upcoming score: 10 (week) + 30 (high) = 40 pts
      expect(plan.recommendedTasks.first.task.id, 't_overdue');
      expect(plan.recommendedTasks.first.isOverdue, isTrue);
      expect(plan.recommendedTasks.first.primaryReason, contains('Overdue'));
    });

    test('Completed tasks are strictly excluded from the daily plan', () {
      final completedTask = AppTask(
        id: 't_done',
        title: 'Already finished',
        status: 'completed',
        priority: 'High',
        createdAt: fixedNow,
        updatedAt: fixedNow,
        userId: 'u1',
      );

      final pendingTask = AppTask(
        id: 't_pending',
        title: 'Still to do',
        status: 'pending',
        priority: 'Low',
        createdAt: fixedNow,
        updatedAt: fixedNow,
        userId: 'u1',
      );

      final plan = engine.generatePlan(
        tasks: [completedTask, pendingTask],
        availableMinutes: 120,
        referenceNow: fixedNow,
      );

      expect(plan.recommendedTasks.length, 1);
      expect(plan.recommendedTasks.first.task.id, 't_pending');
      expect(plan.pendingTaskCount, 1);
    });

    test('Dismissed tasks are skipped from the recommendations without deleting data', () {
      final task1 = AppTask(
        id: 't1',
        title: 'Task 1',
        status: 'pending',
        priority: 'High',
        createdAt: fixedNow,
        updatedAt: fixedNow,
        userId: 'u1',
      );

      final task2 = AppTask(
        id: 't2',
        title: 'Task 2',
        status: 'pending',
        priority: 'Medium',
        createdAt: fixedNow,
        updatedAt: fixedNow,
        userId: 'u1',
      );

      final planWithDismiss = engine.generatePlan(
        tasks: [task1, task2],
        availableMinutes: 120,
        dismissedTaskIds: {'t1'},
        referenceNow: fixedNow,
      );

      expect(planWithDismiss.recommendedTasks.length, 1);
      expect(planWithDismiss.recommendedTasks.first.task.id, 't2');
    });

    test('Correctly identifies when plan exceeds available time budget', () {
      final tasks = List.generate(
        6,
        (i) => AppTask(
          id: 'task_$i',
          title: 'Task number $i',
          status: 'pending',
          priority: 'High',
          createdAt: fixedNow.subtract(Duration(hours: i)),
          updatedAt: fixedNow,
          userId: 'u1',
        ),
      );

      // Available budget is only 60 minutes, but at least 3 tasks are recommended (3 * 30 = 90 min)
      final plan = engine.generatePlan(
        tasks: tasks,
        availableMinutes: 60,
        referenceNow: fixedNow,
      );

      expect(plan.totalEstimatedMinutes, 90);
      expect(plan.availableMinutes, 60);
      expect(plan.exceedsAvailableTime, isTrue);
    });

    test('Empty task list produces clean empty plan', () {
      final emptyPlan = engine.generatePlan(
        tasks: [],
        availableMinutes: 120,
        referenceNow: fixedNow,
      );

      expect(emptyPlan.recommendedTasks, isEmpty);
      expect(emptyPlan.totalEstimatedMinutes, 0);
      expect(emptyPlan.exceedsAvailableTime, isFalse);
    });
  });
}
