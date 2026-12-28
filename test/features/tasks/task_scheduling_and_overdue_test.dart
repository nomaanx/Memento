import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/domain/utils/task_due_date_utils.dart';
import 'package:memento/features/tasks/presentation/screens/create_edit_task_screen.dart';
import 'package:memento/features/projects/domain/entities/project.dart';
import 'package:memento/features/projects/presentation/providers/project_provider.dart';

class FakeProjectsNotifier extends ProjectsNotifier {
  @override
  Future<List<Project>> build() async => const [];
}

void main() {
  group('TaskDueDateUtils.isTaskOverdue', () {
    final base = DateTime(2026, 12, 9);

    AppTask makeTask({DateTime? dueDate, String status = 'pending'}) => AppTask(
          id: 't1',
          userId: 'u1',
          title: 'Test Task',
          status: status,
          dueDate: dueDate,
          createdAt: base,
          updatedAt: base,
        );

    test('today before due time is not overdue', () {
      final task = makeTask(dueDate: DateTime(2026, 12, 9, 17, 30));
      expect(
        TaskDueDateUtils.isTaskOverdue(task, now: DateTime(2026, 12, 9, 17, 29)),
        isFalse,
      );
    });

    test('today at exact due time is not overdue', () {
      final task = makeTask(dueDate: DateTime(2026, 12, 9, 17, 30));
      expect(
        TaskDueDateUtils.isTaskOverdue(task, now: DateTime(2026, 12, 9, 17, 30)),
        isFalse,
      );
    });

    test('today after due time is overdue', () {
      final task = makeTask(dueDate: DateTime(2026, 12, 9, 17, 30));
      expect(
        TaskDueDateUtils.isTaskOverdue(task, now: DateTime(2026, 12, 9, 17, 31)),
        isTrue,
      );
    });

    test('date-only task is not overdue during its due date', () {
      final task = makeTask(dueDate: DateTime(2026, 12, 9));
      expect(
        TaskDueDateUtils.isTaskOverdue(task, now: DateTime(2026, 12, 9, 23, 59)),
        isFalse,
      );
    });

    test('date-only task becomes overdue after local due date ends', () {
      final task = makeTask(dueDate: DateTime(2026, 12, 9));
      expect(
        TaskDueDateUtils.isTaskOverdue(task, now: DateTime(2026, 12, 10, 0, 0)),
        isTrue,
      );
    });

    test('tomorrow is not overdue', () {
      final task = makeTask(dueDate: DateTime(2026, 12, 10, 9, 0));
      expect(
        TaskDueDateUtils.isTaskOverdue(task, now: DateTime(2026, 12, 9, 12, 0)),
        isFalse,
      );
    });

    test('yesterday pending is overdue', () {
      final task = makeTask(dueDate: DateTime(2026, 12, 8, 18, 0));
      expect(
        TaskDueDateUtils.isTaskOverdue(task, now: DateTime(2026, 12, 9, 9, 0)),
        isTrue,
      );
    });

    test('completed task is never overdue', () {
      final task = makeTask(
        dueDate: DateTime(2026, 12, 1, 9, 0),
        status: 'completed',
      );
      expect(
        TaskDueDateUtils.isTaskOverdue(task, now: DateTime(2026, 12, 9, 9, 0)),
        isFalse,
      );
    });

    test('task without due date is never overdue', () {
      final task = makeTask(dueDate: null);
      expect(
        TaskDueDateUtils.isTaskOverdue(task, now: DateTime(2026, 12, 9, 9, 0)),
        isFalse,
      );
    });
  });

  group('CreateEditTaskScreen Urgent priority & Due Time UI', () {
    testWidgets('shows Urgent priority and Due Time field', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            projectsProvider.overrideWith(() => FakeProjectsNotifier()),
          ],
          child: const MaterialApp(home: CreateEditTaskScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Urgent'), findsOneWidget);
      expect(find.text('Due Time'), findsOneWidget);
      expect(find.text('No time set'), findsOneWidget);
    });
  });
}
