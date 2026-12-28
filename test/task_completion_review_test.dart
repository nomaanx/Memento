import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:memento/features/tasks/domain/entities/task.dart';
import 'package:memento/features/tasks/domain/utils/task_due_date_utils.dart';
import 'package:memento/features/tasks/presentation/widgets/task_completion_review_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('TaskCompletionReviewSheet blocks empty submission and shows role questions', (tester) async {
    final now = DateTime(2026, 12, 25);
    final task = AppTask(
      id: 't1',
      userId: 'u1',
      title: 'Ship Auth Fix',
      status: 'pending',
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: TaskCompletionReviewSheet(task: task, roleTag: 'Engineer'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('What did you ship or verify (test, PR, or build)?'), findsOneWidget);
    expect(find.text('Done & Verified'), findsOneWidget);

    // Tapping Confirm Completion without answers should show validation errors
    await tester.tap(find.text('Confirm Completion'));
    await tester.pumpAndSettle();
    expect(find.text('Required'), findsNWidgets(3));
  });

  test('TaskDueDateUtils.isTaskOverdue handles date-only and explicit time', () {
    final base = DateTime(2026, 12, 25);
    final t = AppTask(
      id: 't2',
      userId: 'u1',
      title: 'Test',
      status: 'pending',
      dueDate: DateTime(2026, 12, 25, 17, 0),
      createdAt: base,
      updatedAt: base,
    );
    expect(TaskDueDateUtils.isTaskOverdue(t, now: DateTime(2026, 12, 25, 16, 59)), isFalse);
    expect(TaskDueDateUtils.isTaskOverdue(t, now: DateTime(2026, 12, 25, 17, 1)), isTrue);
  });
}
