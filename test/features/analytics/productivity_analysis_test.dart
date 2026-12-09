import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/goals/domain/entities/goal.dart';

void main() {
  group('Productivity Analysis Logic Tests', () {
    test('Calculates task completion rate correctly excluding cancelled tasks', () {
      final tasks = [
        AppTask(
          id: 't1',
          title: 'Complete Neural Networks chapter',
          status: 'completed',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
        AppTask(
          id: 't2',
          title: 'Build PyTorch evaluation harness',
          status: 'completed',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
        AppTask(
          id: 't3',
          title: 'Write project proposal',
          status: 'pending',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
        AppTask(
          id: 't4',
          title: 'Discarded research spike',
          status: 'cancelled',
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
      ];

      int completedTasks = 0;
      int cancelledTasks = 0;
      for (final t in tasks) {
        if (t.status == 'completed') completedTasks++;
        if (t.status == 'cancelled') cancelledTasks++;
      }

      final countableTasks = tasks.length - cancelledTasks;
      final completionRate = countableTasks > 0 ? (completedTasks / countableTasks) : 0.0;

      // 2 completed out of 3 countable (excluding 1 cancelled) = 66.67%
      expect(completedTasks, 2);
      expect(cancelledTasks, 1);
      expect(countableTasks, 3);
      expect(completionRate, closeTo(0.666, 0.001));
    });

    test('Cancelled tasks with past due dates are never counted as overdue', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final tasks = [
        AppTask(
          id: 't1',
          title: 'Active late task',
          status: 'pending',
          dueDate: yesterday,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
        AppTask(
          id: 't2',
          title: 'Cancelled late task',
          status: 'cancelled',
          dueDate: yesterday,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
      ];

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      int overdueTasks = 0;

      for (final t in tasks) {
        if (t.status != 'completed' && t.status != 'cancelled' && t.dueDate != null) {
          final due = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
          if (due.isBefore(todayStart)) {
            overdueTasks++;
          }
        }
      }

      expect(overdueTasks, 1);
    });

    test('Average project progress correctly handles empty and non-empty projects', () {
      final projects = [
        Project(
          id: 'p1',
          name: 'Project Alpha',
          progress: 1.0,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
        Project(
          id: 'p2',
          name: 'Project Beta',
          progress: 0.5,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
        Project(
          id: 'p3',
          name: 'Project Gamma',
          progress: 0.0,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
      ];

      double sum = 0.0;
      for (final p in projects) {
        sum += p.progress;
      }
      final avg = projects.isNotEmpty ? sum / projects.length : 0.0;

      expect(avg, 0.5);
    });

    test('Goal completion count correctly filters completed vs active goals', () {
      final goals = [
        Goal(
          id: 'g1',
          title: 'Become AI Engineer',
          status: 'completed',
          targetValue: 100,
          currentValue: 100,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
        Goal(
          id: 'g2',
          title: 'Build Portfolio',
          status: 'in_progress',
          targetValue: 10,
          currentValue: 3,
          createdAt: DateTime(2026, 1, 1),
          updatedAt: DateTime(2026, 1, 1),
          userId: 'user1',
        ),
      ];

      final completed = goals.where((g) => g.isCompleted).length;
      expect(completed, 1);
      expect(goals.length, 2);
    });
  });
}
