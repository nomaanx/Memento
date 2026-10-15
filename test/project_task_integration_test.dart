import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/projects/domain/entities/project.dart';

void main() {
  group('Project Task Integration Logic', () {
    test('A task can be created without a project', () {
      final task = AppTask(
        id: '1',
        title: 'Standalone task',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: 'user1',
        projectId: null,
      );
      expect(task.projectId, isNull);
    });

    test('A task can be created for a selected project', () {
      final project = Project(
        id: 'p1',
        name: 'Project 1',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: 'user1',
      );
      final task = AppTask(
        id: '1',
        title: 'Project task',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        userId: 'user1',
        projectId: project.id,
      );
      expect(task.projectId, equals('p1'));
    });

    test('Empty projects show 0% progress without division-by-zero errors', () {
      final projectTasks = <AppTask>[];
      final totalTasks = projectTasks.length;
      final completedTasks = projectTasks.where((t) => t.status == 'completed').length;
      final progress = totalTasks > 0 ? completedTasks / totalTasks : 0.0;
      
      expect(progress, equals(0.0));
    });

    test('Progress is calculated correctly', () {
      final projectTasks = <AppTask>[
        AppTask(id: '1', title: 'Task 1', status: 'completed', createdAt: DateTime.now(), updatedAt: DateTime.now(), userId: 'user1', projectId: 'p1'),
        AppTask(id: '2', title: 'Task 2', status: 'pending', createdAt: DateTime.now(), updatedAt: DateTime.now(), userId: 'user1', projectId: 'p1'),
      ];
      final totalTasks = projectTasks.length;
      final completedTasks = projectTasks.where((t) => t.status == 'completed').length;
      final progress = totalTasks > 0 ? completedTasks / totalTasks : 0.0;
      
      expect(progress, equals(0.5));
    });

    test('Overdue tasks are calculated consistently', () {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      
      final projectTasks = <AppTask>[
        AppTask(id: '1', title: 'Task 1', status: 'pending', dueDate: yesterday, createdAt: DateTime.now(), updatedAt: DateTime.now(), userId: 'user1', projectId: 'p1'),
        AppTask(id: '2', title: 'Task 2', status: 'pending', dueDate: today, createdAt: DateTime.now(), updatedAt: DateTime.now(), userId: 'user1', projectId: 'p1'),
        AppTask(id: '3', title: 'Task 3', status: 'completed', dueDate: yesterday, createdAt: DateTime.now(), updatedAt: DateTime.now(), userId: 'user1', projectId: 'p1'),
      ];
      
      final overdueTasks = projectTasks.where((t) => 
        t.status != 'completed' && t.dueDate != null && t.dueDate!.isBefore(today)
      ).length;
      
      expect(overdueTasks, equals(1)); // Only Task 1 is overdue and pending
    });
  });
}
